#pragma once

#include "Math4D.hh"
#include <chrono>
#include <cstddef>
#include <vector>

namespace Shattered4D {

    struct SimulationStats {
        double fps              = 0.0;        // Render frames per second
        double tps              = 0.0;        // 4D rotation/physics ticks per second
        simd_float4 position4D  = {0,0,0,0};  // Live 4D coordinates (X, Y, Z, W)
        double shapeAccuracyPct = 100.0;      // Mathematical 4D isometry accuracy (%)
        size_t vertexCount      = 0;
        size_t edgeCount        = 0;
        size_t polygonCount     = 0;          // 2D faces (e.g., 24 squares on a tesseract)
    };

    class StatsTracker4D {
    public:
        void bindMesh(const Polytope4D& mesh, size_t explicitPolygonCount = 0);
        void recordTick(const Rotation4D& rot);
        void recordFrame();

        const SimulationStats& stats() const { return _stats; }

    private:
        static size_t estimatePolygons(size_t v, size_t e);

        std::vector<simd_float4> _baseVerts;
        std::vector<std::pair<int, int>> _edges;
        std::vector<float> _baseRadius;
        std::vector<float> _baseEdgeLen;
        SimulationStats _stats;

        std::chrono::steady_clock::time_point _lastTick{};
        std::chrono::steady_clock::time_point _lastFrame{};
        bool _hasLastTick  = false;
        bool _hasLastFrame = false;
    };

} // namespace Shattered4D
