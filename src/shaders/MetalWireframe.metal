#include <metal_stdlib>
using namespace metal;

struct VertexIn {
    float2 position  [[attribute(0)]];
    float2 uv        [[attribute(1)]];
    float  luminance [[attribute(2)]];
    float  alpha     [[attribute(3)]];
    float  isNode    [[attribute(4)]];
};

struct VertexOut {
    float4 position [[position]];
    float2 uv;
    float  luminance;
    float  alpha;
    float  isNode;
};

vertex VertexOut wireframe_vertex(VertexIn in [[stage_in]]) {
    VertexOut out;
    out.position  = float4(in.position, 0.0, 1.0);
    out.uv        = in.uv;
    out.luminance = in.luminance;
    out.alpha     = in.alpha;
    out.isNode    = in.isNode;
    return out;
}

fragment float4 wireframe_fragment(VertexOut in [[stage_in]]) {
    float edgeFalloff = 1.0;
    if (in.isNode > 0.5) {
        // Crisp anti-aliased circle for vertex nodes
        float dist = length(in.uv);
        edgeFalloff = 1.0 - smoothstep(0.65, 1.0, dist);
    } else {
        // Soft anti-aliased falloff across line thickness
        float dist = abs(in.uv.y);
        edgeFalloff = 1.0 - smoothstep(0.55, 1.0, dist);
    }

    float finalAlpha = in.alpha * edgeFalloff;
    if (finalAlpha <= 0.001) discard_fragment();

    return float4(float3(in.luminance), finalAlpha);
}
