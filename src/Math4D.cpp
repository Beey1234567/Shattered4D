#include "Math4D.hh"

namespace Shattered4D {

    Polytope4D Polytope4D::createTesseract() {
        Polytope4D mesh;
        mesh.vertices.reserve(16);
        mesh.edges.reserve(32);

        for (int i = 0; i < 16; ++i) {
            mesh.vertices.push_back(simd_make_float4(
                (i & 1) ? 1.0f : -1.0f,
                (i & 2) ? 1.0f : -1.0f,
                (i & 4) ? 1.0f : -1.0f,
                (i & 8) ? 1.0f : -1.0f
            ));
        }

        for (int i = 0; i < 16; ++i) {
            for (int bit = 0; bit < 4; ++bit) {
                int neighbor = i ^ (1 << bit);
                if (i < neighbor) {
                    mesh.edges.emplace_back(i, neighbor);
                }
            }
        }

        return mesh;
    }

    Polytope4D Polytope4D::createHypersphere(float radius, int segments) {
        Polytope4D mesh;
        int ringsW = segments / 2;
        int ringsZ = segments / 2;
        int ptsPerRing = segments;

        for (int i = 1; i < ringsW; ++i) {
            float psi = M_PI * static_cast<float>(i) / ringsW;
            float sinPsi = std::sin(psi);
            float cosPsi = std::cos(psi);

            for (int j = 1; j < ringsZ; ++j) {
                float theta = M_PI * static_cast<float>(j) / ringsZ;
                float sinTheta = std::sin(theta);
                float cosTheta = std::cos(theta);

                for (int k = 0; k < ptsPerRing; ++k) {
                    float phi = 2.0f * M_PI * static_cast<float>(k) / ptsPerRing;
                    mesh.vertices.push_back(simd_make_float4(
                        radius * sinPsi * sinTheta * std::cos(phi),
                        radius * sinPsi * sinTheta * std::sin(phi),
                        radius * sinPsi * cosTheta,
                        radius * cosPsi
                    ));
                }
            }
        }

        int validW = ringsW - 1;
        int validZ = ringsZ - 1;
        auto idx = [&](int i, int j, int k) {
            return (i * validZ + j) * ptsPerRing + (k % ptsPerRing);
        };

        for (int i = 0; i < validW; ++i) {
            for (int j = 0; j < validZ; ++j) {
                for (int k = 0; k < ptsPerRing; ++k) {
                    int current = idx(i, j, k);
                    mesh.edges.emplace_back(current, idx(i, j, k + 1));
                    if (j + 1 < validZ) {
                        mesh.edges.emplace_back(current, idx(i, j + 1, k));
                    }
                    if (i + 1 < validW) {
                        mesh.edges.emplace_back(current, idx(i + 1, j, k));
                    }
                }
            }
        }

        return mesh;
    }

        Polytope4D Polytope4D::createPentachoron(float scale) {
            Polytope4D mesh;
            mesh.vertices.reserve(5);
            mesh.edges.reserve(10);
    
            const float invSqrt5 = 1.0f / std::sqrt(5.0f);
    
            // Exact regular 4-simplex (5-cell) coordinates centered at origin
            mesh.vertices.push_back(simd_make_float4( 1.0f,  1.0f,  1.0f, -invSqrt5) * scale);
            mesh.vertices.push_back(simd_make_float4( 1.0f, -1.0f, -1.0f, -invSqrt5) * scale);
            mesh.vertices.push_back(simd_make_float4(-1.0f,  1.0f, -1.0f, -invSqrt5) * scale);
            mesh.vertices.push_back(simd_make_float4(-1.0f, -1.0f,  1.0f, -invSqrt5) * scale);
            mesh.vertices.push_back(simd_make_float4( 0.0f,  0.0f,  0.0f,  4.0f * invSqrt5) * scale);
    
            // Complete graph K5: every vertex connects to every other vertex (10 edges)
            for (int i = 0; i < 5; ++i) {
                for (int j = i + 1; j < 5; ++j) {
                    mesh.edges.emplace_back(i, j);
                }
            }
    
            return mesh;
        }
} // namespace Shattered4D
