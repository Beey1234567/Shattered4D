#pragma once

#include "Math4D.hh"
#include "Camera3D.hh"
#include <algorithm>
#include <cmath>
#include <vector>

namespace Shattered4D {

    struct StyledEdge2D {
        simd_float2 start;      // NDC [-1, 1]
        simd_float2 end;        // NDC [-1, 1]
        float startLuminance;   // Grayscale brightness [0.0 - 1.0]
        float endLuminance;     // Grayscale brightness [0.0 - 1.0]
        float startAlpha;       // Opacity [0.0 - 1.0]
        float endAlpha;         // Opacity [0.0 - 1.0]
        float thickness;        // Pixel width scaled by 3D/4D proximity
        float depthScore;       // Combined W + Z depth for painter's sorting
    };

    struct StyledNode2D {
        simd_float2 position;   // NDC [-1, 1]
        float luminance;        // Grayscale brightness [0.0 - 1.0]
        float alpha;            // Opacity [0.0 - 1.0]
        float radius;           // Pixel radius scaled by proximity
        float depthScore;
    };

    struct StyledFrame2D {
        std::vector<StyledEdge2D> edges;
        std::vector<StyledNode2D> nodes;
    };

    struct DepthStyleConfig {
        float nearLuminance  = 0.96f; // Crisp silver-white at +W
        float farLuminance   = 0.28f; // Subtle slate gray at -W
        float nearAlpha      = 0.95f;
        float farAlpha       = 0.30f;
        float wRange         = 1.4f;  // Expected |w| bound for normalization
        float baseThickness  = 1.75f; // Base line width in pixels
        float baseNodeRadius = 2.8f;  // Base vertex dot radius in pixels
        float cameraW        = 2.8f;  // Matches Math4D::projectTo3D default
    };

    namespace DepthStyle4D {

        // Maps rotated 4D W coordinate into smooth grayscale luminance + alpha
        inline simd_float2 shadeFromW(float w, const DepthStyleConfig& cfg) {
            float t = (w + cfg.wRange) / (2.0f * cfg.wRange);
            t = std::clamp(t, 0.0f, 1.0f);
            float smoothT = t * t * (3.0f - 2.0f * t);

            float lum   = cfg.farLuminance + (cfg.nearLuminance - cfg.farLuminance) * smoothT;
            float alpha = cfg.farAlpha     + (cfg.nearAlpha     - cfg.farAlpha)     * smoothT;
            return simd_make_float2(lum, alpha);
        }

        // Full pure-C++ pipeline: Polytope4D -> Math4D -> Camera3D -> Depth-Sorted Monochrome Frame
        inline StyledFrame2D buildFrame(const Polytope4D& mesh,
                                        const Rotation4D& rot,
                                        const Camera3D& cam,
                                        float aspectRatio,
                                        const DepthStyleConfig& cfg = {}) {
            const size_t vCount = mesh.vertices.size();
            std::vector<simd_float2> ndcVerts(vCount);
            std::vector<simd_float2> shades(vCount); // .x = luminance, .y = alpha
            std::vector<float> proximity(vCount);
            std::vector<float> depthScores(vCount);

            StyledFrame2D frame;
            frame.nodes.reserve(vCount);
            frame.edges.reserve(mesh.edges.size());

            // 1. Transform vertices through Math4D + Camera3D
            for (size_t i = 0; i < vCount; ++i) {
                simd_float4 v4  = Math4D::rotate(mesh.vertices[i], rot);
                simd_float3 v3  = Math4D::projectTo3D(v4, cfg.cameraW);
                simd_float3 ndc = cam.projectToNDC(v3, aspectRatio);

                ndcVerts[i]    = simd_make_float2(ndc.x, ndc.y);
                shades[i]      = shadeFromW(v4.w, cfg);

                float wDist    = std::max(0.1f, cfg.cameraW - v4.w);
                depthScores[i] = ndc.z + wDist;
                proximity[i]   = std::clamp(3.2f / depthScores[i], 0.45f, 1.85f);

                frame.nodes.push_back({
                    ndcVerts[i],
                    shades[i].x,
                    shades[i].y,
                    cfg.baseNodeRadius * proximity[i],
                    depthScores[i]
                });
            }

            // 2. Build styled edges with per-endpoint grayscale shading and thickness
            for (const auto& edge : mesh.edges) {
                int a = edge.first;
                int b = edge.second;

                float avgProx  = 0.5f * (proximity[a] + proximity[b]);
                float avgDepth = 0.5f * (depthScores[a] + depthScores[b]);

                frame.edges.push_back({
                    ndcVerts[a],
                    ndcVerts[b],
                    shades[a].x,
                    shades[b].x,
                    shades[a].y,
                    shades[b].y,
                    cfg.baseThickness * avgProx,
                    avgDepth
                });
            }

            // 3. Back-to-front Painter's sort so bright +W foreground edges overlap cleanly
            std::sort(frame.edges.begin(), frame.edges.end(),
                [](const StyledEdge2D& lhs, const StyledEdge2D& rhs) {
                    return lhs.depthScore > rhs.depthScore;
                });

            std::sort(frame.nodes.begin(), frame.nodes.end(),
                [](const StyledNode2D& lhs, const StyledNode2D& rhs) {
                    return lhs.depthScore > rhs.depthScore;
                });

            return frame;
        }

    } // namespace DepthStyle4D

} // namespace Shattered4D
