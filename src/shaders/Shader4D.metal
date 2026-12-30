#include <metal_stdlib>
using namespace metal;

struct VertexOut {
    float4 position [[position]];
    float4 color;
};

vertex VertexOut vertex_main(const device float3* vertices [[buffer(0)]],
                             constant float& aspect [[buffer(1)]],
                             uint vid [[vertex_id]]) {
    VertexOut out;
    float3 pos = vertices[vid];

    // 3D -> 2D Perspective Projection
    float zOffset = 3.2 - pos.z;
    out.position = float4((pos.x / zOffset) / aspect, pos.y / zOffset, 0.0, 1.0);

    // Depth-based color tint (shifts smoothly from deep violet/blue to bright cyan)
    float depth = clamp((pos.z + 1.0) * 0.5, 0.0, 1.0);
    out.color = float4(0.15 + depth * 0.45, 0.65 + depth * 0.35, 1.0, 1.0);

    return out;
}

fragment float4 fragment_main(VertexOut in [[stage_in]]) {
    return in.color;
}
