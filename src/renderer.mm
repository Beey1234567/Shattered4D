#import "renderer.hh"
#import "RegisterTitle.hh"
#import "Math4D.hh"
#import "Camera3D.hh"
#import "DepthStyle4D.hh"
#import "4DStats.hh"
#import "MetalWireframeView.hh"
#import "StatsHUD.hh"
#include <algorithm>
#include <cmath>

namespace {
    Shattered4D::PolytopeType gActiveShape = Shattered4D::PolytopeType::Tesseract;
}

namespace Shattered4D {

    void setActivePolytope(PolytopeType type) {
        gActiveShape = type;
    }

    PolytopeType activePolytope() {
        return gActiveShape;
    }

} // namespace Shattered4D

@interface SimulationRenderView : MetalWireframeView
@property (nonatomic, strong) NSTimer *simTimer;
@end

@implementation SimulationRenderView {
    Shattered4D::Polytope4D _mesh;
    Shattered4D::Rotation4D _rot;
    Shattered4D::Camera3D _cam;
    Shattered4D::StatsTracker4D _statsTracker;
    StatsHUD *_hud;
    double _elapsedTime;
}

- (instancetype)initWithFrame:(NSRect)frameRect {
    if ((self = [super initWithFrame:frameRect])) {
        // Ensure pure pitch-black background for maximum contrast
        self.clearColor = MTLClearColorMake(0.0, 0.0, 0.0, 1.0);

        // 1. Load active 4D polytope
        if (Shattered4D::activePolytope() == Shattered4D::PolytopeType::Hypersphere) {
            _mesh = Shattered4D::Polytope4D::createHypersphere(1.3f, 16);
            _statsTracker.bindMesh(_mesh, _mesh.vertices.size());
        } else if (Shattered4D::activePolytope() == Shattered4D::PolytopeType::Pentachoron) {
            _mesh = Shattered4D::Polytope4D::createPentachoron(1.15f);
            _statsTracker.bindMesh(_mesh, 10); // 10 triangular 2-faces
        } else {
            _mesh = Shattered4D::Polytope4D::createTesseract();
            _statsTracker.bindMesh(_mesh, 24); // 24 square 2-faces
        }

        // Start at a slight 4D angle so the inner/outer cubes are immediately visible on frame 1
        _rot.xw = 0.45f;
        _rot.yw = 0.30f;
        _rot.xy = 0.20f;

        // 2. Attach bottom-right monochrome StatsHUD (8px padding, sharp 0px corners)
        _hud = [[StatsHUD alloc] init];
        [self addSubview:_hud];
        [NSLayoutConstraint activateConstraints:@[
            [_hud.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-12.0],
            [_hud.bottomAnchor constraintEqualToAnchor:self.bottomAnchor constant:-12.0]
        ]];

        // 3. Attach bottom-left "Change" button (4px padding, gray fill, black border, dark gray text)
        Shattered4D::attachChangeShapeButton(self);

        // 4. Submit initial frame immediately so there is zero blank delay on launch
        [self stepSimulation];

        // 5. Start autonomous 60Hz 4D rotation & telemetry loop
        _simTimer = [NSTimer scheduledTimerWithTimeInterval:1.0 / 60.0
                                                     target:self
                                                   selector:@selector(stepSimulation)
                                                   userInfo:nil
                                                    repeats:YES];
        [[NSRunLoop mainRunLoop] addTimer:_simTimer forMode:NSRunLoopCommonModes];
    }
    return self;
}

- (void)viewWillMoveToWindow:(NSWindow *)newWindow {
    [super viewWillMoveToWindow:newWindow];
    // Cleanly stop timer when switching to SelectScreen so zero cycles leak
    if (newWindow == nil && _simTimer) {
        [_simTimer invalidate];
        _simTimer = nil;
    }
}

- (void)stepSimulation {
    const float dt = 1.0f / 60.0f;
    _elapsedTime += dt;

    // Autonomous smooth multi-plane 4D choreography (XW, YW, ZW + subtle 3D drift)
    _rot.xw += 0.55f * dt;
    _rot.yw += 0.38f * dt * std::cos(static_cast<float>(_elapsedTime) * 0.25f);
    _rot.zw += 0.27f * dt;
    _rot.xy += 0.14f * dt;

    // Record 4D physics tick & verify 100% mathematical shape accuracy
    _statsTracker.recordTick(_rot);
    _statsTracker.recordFrame();
    [_hud updateWithStats:_statsTracker.stats()];

    // Use drawableSize if ready, otherwise fall back to Retina-scaled bounds
    float w = static_cast<float>(self.drawableSize.width);
    float h = static_cast<float>(self.drawableSize.height);
    if (w <= 1.0f || h <= 1.0f) {
        CGFloat scale = self.window ? self.window.backingScaleFactor : 2.0;
        w = std::max(1.0f, static_cast<float>(NSWidth(self.bounds) * scale));
        h = std::max(1.0f, static_cast<float>(NSHeight(self.bounds) * scale));
    }
    float aspect = w / h;

    // Build monochrome depth-sorted frame and submit to Metal
    auto frame = Shattered4D::DepthStyle4D::buildFrame(_mesh, _rot, _cam, aspect);
    [self submitFrame:frame];
}

@end

void registerSimulationScreens() {
    auto &registry = Shattered4D::RegisterTitle::instance();

    // Register main 4D Simulation render screen
    registry.registerScreen("Simulation", [](NSRect frame) -> NSView* {
        return [[SimulationRenderView alloc] initWithFrame:frame];
    });

    // Register SelectScreen (Tesseract -> Hypersphere) to update active shape and return
    Shattered4D::registerSelectScreen([](Shattered4D::PolytopeType chosen) {
        Shattered4D::setActivePolytope(chosen);
    }, "Simulation");
}
