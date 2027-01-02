#pragma once

#include <simd/simd.h>
#include <cmath>
#include <utility>
#include <vector>

namespace Shattered4D {

    enum class RotationPlane {
        XY, XZ, YZ, XW, YW, ZW
    };

    struct Rotation4D {
        float xy = 0.0f;
        float xz = 0.0f;
        float yz = 0.0f;
        float xw = 0.0f;
        float yw = 0.0f;
        float zw = 0.0f;
    };

    namespace Math4D {
        inline simd_float4 rotateXY(simd_float4 v, float angle) {
            float c = std::cos(angle), s = std::sin(angle);
            return simd_make_float4(v.x * c - v.y * s, v.x * s + v.y * c, v.z, v.w);
        }

        inline simd_float4 rotateXZ(simd_float4 v, float angle) {
            float c = std::cos(angle), s = std::sin(angle);
            return simd_make_float4(v.x * c - v.z * s, v.y, v.x * s + v.z * c, v.w);
        }

        inline simd_float4 rotateYZ(simd_float4 v, float angle) {
            float c = std::cos(angle), s = std::sin(angle);
            return simd_make_float4(v.x, v.y * c - v.z * s, v.y * s + v.z * c, v.w);
        }

        inline simd_float4 rotateXW(simd_float4 v, float angle) {
            float c = std::cos(angle), s = std::sin(angle);
            return simd_make_float4(v.x * c - v.w * s, v.y, v.z, v.x * s + v.w * c);
        }

        inline simd_float4 rotateYW(simd_float4 v, float angle) {
            float c = std::cos(angle), s = std::sin(angle);
            return simd_make_float4(v.x, v.y * c - v.w * s, v.z, v.y * s + v.w * c);
        }

        inline simd_float4 rotateZW(simd_float4 v, float angle) {
            float c = std::cos(angle), s = std::sin(angle);
            return simd_make_float4(v.x, v.y, v.z * c - v.w * s, v.z * s + v.w * c);
        }

        inline simd_float4 rotate(simd_float4 v, const Rotation4D& r) {
            if (r.xy != 0.0f) v = rotateXY(v, r.xy);
            if (r.xz != 0.0f) v = rotateXZ(v, r.xz);
            if (r.yz != 0.0f) v = rotateYZ(v, r.yz);
            if (r.xw != 0.0f) v = rotateXW(v, r.xw);
            if (r.yw != 0.0f) v = rotateYW(v, r.yw);
            if (r.zw != 0.0f) v = rotateZW(v, r.zw);
            return v;
        }

        inline simd_float3 projectTo3D(simd_float4 v, float cameraW = 2.8f) {
            float distance = cameraW - v.w;
            if (distance < 0.1f) distance = 0.1f;
            float wFactor = 1.0f / distance;
            return simd_make_float3(v.x * wFactor, v.y * wFactor, v.z * wFactor);
        }
    } // namespace Math4D

    struct Polytope4D {
        std::vector<simd_float4> vertices;
        std::vector<std::pair<int, int>> edges;

        static Polytope4D createTesseract();
        static Polytope4D createHypersphere(float radius = 1.3f, int segments = 16);
        static Polytope4D createPentachoron(float scale = 1.4f);
    };

} // namespace Shattered4D
