#import "MetalWireframeView.hh"
#include <algorithm>
#include <cmath>
#include <vector>
#include <cstring>

namespace {
    struct MetalVertex {
        simd_float2 position;  // NDC [-1, 1]
        simd_float2 uv;        // Local quad/circle coords for smooth edge AA
        float luminance;       // Monochrome gray brightness
        float alpha;           // Opacity
        float isNode;          // 0.0 = line quad, 1.0 = circular vertex node
        float pad;
    };
}

@interface MetalWireframeView ()
- (id<MTLLibrary>)loadWireframeLibrary:(NSError **)error;
- (void)buildPipeline;
@end

@implementation MetalWireframeView {
    id<MTLCommandQueue> _commandQueue;
    id<MTLRenderPipelineState> _pipelineState;
    id<MTLBuffer> _vertexBuffer;
    NSUInteger _vertexBufferCapacity;
    std::vector<MetalVertex> _vertexBatch;
}

- (instancetype)initWithFrame:(NSRect)frameRect {
    id<MTLDevice> device = MTLCreateSystemDefaultDevice();
    if (!device) {
        NSLog(@"[Shattered4D] ERROR: MTLCreateSystemDefaultDevice() returned nil!");
    }
    if ((self = [super initWithFrame:frameRect device:device])) {
        self.wantsLayer = YES;
        self.layer.backgroundColor = [[NSColor blackColor] CGColor];

        self.delegate = self;
        self.colorPixelFormat = MTLPixelFormatBGRA8Unorm;
        self.sampleCount = 4;
        self.clearColor = MTLClearColorMake(0.0, 0.0, 0.0, 1.0);
        self.framebufferOnly = NO;
        self.preferredFramesPerSecond = 60;
        self.enableSetNeedsDisplay = NO;
        self.paused = NO;

        [self buildPipeline];
    }
    return self;
}

- (id<MTLLibrary>)loadWireframeLibrary:(NSError **)error {
    // 1. Check compiled default.metallib inside Shattered4D.app/Contents/Resources
    id<MTLLibrary> library = [self.device newDefaultLibrary];
    if (library) return library;

    // 2. Check Shattered4D.app/Contents/Resources/shaders/MetalWireframe.metal
    NSString *bundlePath = [[NSBundle mainBundle] pathForResource:@"MetalWireframe"
                                                           ofType:@"metal"
                                                      inDirectory:@"shaders"];
    if (bundlePath) {
        NSString *source = [NSString stringWithContentsOfFile:bundlePath
                                                     encoding:NSUTF8StringEncoding
                                                        error:error];
        if (source) return [self.device newLibraryWithSource:source options:nil error:error];
    }

    // 3. Fallback to src/shaders/MetalWireframe.metal when run from project root
    NSString *source = [NSString stringWithContentsOfFile:@"src/shaders/MetalWireframe.metal"
                                                 encoding:NSUTF8StringEncoding
                                                    error:error];
    if (!source) return nil;
    return [self.device newLibraryWithSource:source options:nil error:error];
}

- (void)buildPipeline {
    NSError *error = nil;
    id<MTLLibrary> library = [self loadWireframeLibrary:&error];
    if (!library) {
        NSLog(@"[Shattered4D] Failed to load MetalWireframe.metal: %@", error);
        return;
    }

    MTLVertexDescriptor *vd = [[MTLVertexDescriptor alloc] init];
    vd.attributes[0].format = MTLVertexFormatFloat2; vd.attributes[0].offset = offsetof(MetalVertex, position);  vd.attributes[0].bufferIndex = 0;
    vd.attributes[1].format = MTLVertexFormatFloat2; vd.attributes[1].offset = offsetof(MetalVertex, uv);        vd.attributes[1].bufferIndex = 0;
    vd.attributes[2].format = MTLVertexFormatFloat;  vd.attributes[2].offset = offsetof(MetalVertex, luminance); vd.attributes[2].bufferIndex = 0;
    vd.attributes[3].format = MTLVertexFormatFloat;  vd.attributes[3].offset = offsetof(MetalVertex, alpha);     vd.attributes[3].bufferIndex = 0;
    vd.attributes[4].format = MTLVertexFormatFloat;  vd.attributes[4].offset = offsetof(MetalVertex, isNode);    vd.attributes[4].bufferIndex = 0;
    vd.layouts[0].stride = sizeof(MetalVertex);

    MTLRenderPipelineDescriptor *desc = [[MTLRenderPipelineDescriptor alloc] init];
    desc.vertexFunction = [library newFunctionWithName:@"wireframe_vertex"];
    desc.fragmentFunction = [library newFunctionWithName:@"wireframe_fragment"];
    desc.vertexDescriptor = vd;
    desc.rasterSampleCount = self.sampleCount;
    desc.colorAttachments[0].pixelFormat = self.colorPixelFormat;

    desc.colorAttachments[0].blendingEnabled = YES;
    desc.colorAttachments[0].rgbBlendOperation = MTLBlendOperationAdd;
    desc.colorAttachments[0].alphaBlendOperation = MTLBlendOperationAdd;
    desc.colorAttachments[0].sourceRGBBlendFactor = MTLBlendFactorSourceAlpha;
    desc.colorAttachments[0].destinationRGBBlendFactor = MTLBlendFactorOneMinusSourceAlpha;
    desc.colorAttachments[0].sourceAlphaBlendFactor = MTLBlendFactorOne;
    desc.colorAttachments[0].destinationAlphaBlendFactor = MTLBlendFactorOneMinusSourceAlpha;

    _pipelineState = [self.device newRenderPipelineStateWithDescriptor:desc error:&error];
    _commandQueue = [self.device newCommandQueue];
}

- (void)submitFrame:(const Shattered4D::StyledFrame2D&)frame {
    _vertexBatch.clear();
    _vertexBatch.reserve((frame.edges.size() + frame.nodes.size()) * 6);

    float w = static_cast<float>(self.drawableSize.width);
    float h = static_cast<float>(self.drawableSize.height);
    if (w <= 1.0f || h <= 1.0f) {
        CGFloat scale = self.window ? self.window.backingScaleFactor : 2.0;
        w = std::max(1.0f, static_cast<float>(NSWidth(self.bounds) * scale));
        h = std::max(1.0f, static_cast<float>(NSHeight(self.bounds) * scale));
    }
    simd_float2 pxToNDC = simd_make_float2(2.0f / w, 2.0f / h);

    // Scale luminance into a clean, architectural gray range (so foreground is crisp gray, not harsh white)
    constexpr float kGrayToneScale = 0.72f;

    // 1. Expand each styled edge into a screen-space quad (2 triangles)
    for (const auto& edge : frame.edges) {
        simd_float2 delta = (edge.end - edge.start) / pxToNDC;
        float len = simd_length(delta);
        if (len < 0.001f) continue;

        simd_float2 dir = delta / len;
        simd_float2 perp = simd_make_float2(-dir.y, dir.x) * (edge.thickness * 0.5f) * pxToNDC;

        simd_float2 p0 = edge.start - perp;
        simd_float2 p1 = edge.start + perp;
        simd_float2 p2 = edge.end   + perp;
        simd_float2 p3 = edge.end   - perp;

        float lumStart = edge.startLuminance * kGrayToneScale;
        float lumEnd   = edge.endLuminance   * kGrayToneScale;

        MetalVertex v0{p0, {0.0f, -1.0f}, lumStart, edge.startAlpha, 0.0f, 0.0f};
        MetalVertex v1{p1, {0.0f,  1.0f}, lumStart, edge.startAlpha, 0.0f, 0.0f};
        MetalVertex v2{p2, {1.0f,  1.0f}, lumEnd,   edge.endAlpha,   0.0f, 0.0f};
        MetalVertex v3{p3, {1.0f, -1.0f}, lumEnd,   edge.endAlpha,   0.0f, 0.0f};

        _vertexBatch.push_back(v0); _vertexBatch.push_back(v1); _vertexBatch.push_back(v2);
        _vertexBatch.push_back(v0); _vertexBatch.push_back(v2); _vertexBatch.push_back(v3);
    }

    // 2. Expand each vertex node into a crisp circular gray dot
    for (const auto& node : frame.nodes) {
        simd_float2 r = simd_make_float2(node.radius, node.radius) * pxToNDC;
        float lumNode = node.luminance * kGrayToneScale;

        MetalVertex v0{node.position + simd_make_float2(-r.x, -r.y), {-1.0f, -1.0f}, lumNode, node.alpha, 1.0f, 0.0f};
        MetalVertex v1{node.position + simd_make_float2(-r.x,  r.y), {-1.0f,  1.0f}, lumNode, node.alpha, 1.0f, 0.0f};
        MetalVertex v2{node.position + simd_make_float2( r.x,  r.y), { 1.0f,  1.0f}, lumNode, node.alpha, 1.0f, 0.0f};
        MetalVertex v3{node.position + simd_make_float2( r.x, -r.y), { 1.0f, -1.0f}, lumNode, node.alpha, 1.0f, 0.0f};

        _vertexBatch.push_back(v0); _vertexBatch.push_back(v1); _vertexBatch.push_back(v2);
        _vertexBatch.push_back(v0); _vertexBatch.push_back(v2); _vertexBatch.push_back(v3);
    }
}

- (void)mtkView:(MTKView *)view drawableSizeWillChange:(CGSize)size {}

- (void)drawInMTKView:(MTKView *)view {
    MTLRenderPassDescriptor *rpd = view.currentRenderPassDescriptor;
    if (!rpd || !_commandQueue) return;

    rpd.colorAttachments[0].loadAction = MTLLoadActionClear;
    rpd.colorAttachments[0].clearColor = MTLClearColorMake(0.0, 0.0, 0.0, 1.0);

    id<MTLCommandBuffer> cmdBuffer = [_commandQueue commandBuffer];
    id<MTLRenderCommandEncoder> encoder = [cmdBuffer renderCommandEncoderWithDescriptor:rpd];

    if (_pipelineState && !_vertexBatch.empty()) {
        NSUInteger requiredBytes = _vertexBatch.size() * sizeof(MetalVertex);

        // Grow reusable MTLBuffer if needed (no 4KB limit!)
        if (!_vertexBuffer || _vertexBufferCapacity < requiredBytes) {
            _vertexBufferCapacity = requiredBytes * 2;
            _vertexBuffer = [self.device newBufferWithLength:_vertexBufferCapacity
                                                     options:MTLResourceStorageModeShared];
        }

        std::memcpy(_vertexBuffer.contents, _vertexBatch.data(), requiredBytes);

        [encoder setRenderPipelineState:_pipelineState];
        [encoder setVertexBuffer:_vertexBuffer offset:0 atIndex:0];
        [encoder drawPrimitives:MTLPrimitiveTypeTriangle
                    vertexStart:0
                    vertexCount:_vertexBatch.size()];
    }

    [encoder endEncoding];
    if (view.currentDrawable) {
        [cmdBuffer presentDrawable:view.currentDrawable];
    }
    [cmdBuffer commit];
}

@end
