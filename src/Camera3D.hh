#pragma once

#include <simd/simd.h>
#include <cmath>

namespace Shattered4D {
    struct Camera3D {
        float distance = 3.2f;
        float fovScale = 1.65f;
        float yaw = 0.0f;
        float pitch = 0.0f;

        inline simd_float3 applyViewOrientation(simd_float3 p) const {
            if (yaw != 0.0f) {
                float cy = std::cos(yaw), sy = std::sin(yaw);
                p = simd_make_float3(p.x * cy + p.z * sy, p.y, -p.x * sy + p.z * cy);
            }
            if (pitch != 0.0f) {
                float cp = std::cos(pitch), sp = std::sin(pitch);
                p = simd_make_float3(p.x, p.y * cp - p.z * sp, p.y * sp + p.z * cp);
            }
            return p;
        }

        inline simd_float3 projectToNDC(simd_float3 p3, float aspectRatio) const {
            simd_float3 v = applyViewOrientation(p3);

            float zDepth = distance - v.z;
            if (zDepth < 0.1f) zDepth = 0.1f;
            
            float factor = fovScale / zDepth;
            float safeAspect = (aspectRatio > 0.011f) ? aspectRatio : 1.0f;

            return simd_make_float3(
                (v.x * factor) / safeAspect,
                v.y * factor,
                zDepth
            );
        }

        inline simd_float2 projectToPixels(simd_float3 p3, float width, float height) const {
            float aspect = (height > 0.0f) ? (width / height) : 1.0f;
            simd_float3 ndc = projectToNDC(p3, aspect);

            return simd_make_float2(
                (ndc.x * 0.5f + 0.5f) * width,
                (ndc.y * 0.5f + 0.5f) * height
            );
        }
    };
}