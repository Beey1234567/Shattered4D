#pragma once

#include "Math4D.hh"
#include <chrono>
#include <cstddef>
#include <vector>

namespace Shattered4D {

    struct SimulationStats {
        double fps              = 0.0;        // Render frames per second
        double tps              = 0.0;        // 4D rotation/physics ticks per second
        double cpuUsagePct      = 0.0;        // Multi-core CPU % (100% = 1 full core, 200% = 2 cores)
        double gpuUsagePct      = 0.0;        // Hardware GPU device utilization %
        double ramUsageMB       = 0.0;        // Physical memory footprint in MB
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
        void sampleSystemMetrics();

        std::vector<simd_float4> _baseVerts;
        std::vector<std::pair<int, int>> _edges;
        std::vector<float> _baseRadius;
        std::vector<float> _baseEdgeLen;
        SimulationStats _stats;

        std::chrono::steady_clock::time_point _lastTick{};
        std::chrono::steady_clock::time_point _lastFrame{};
        std::chrono::steady_clock::time_point _lastSysSample{};
        bool _hasLastTick      = false;
        bool _hasLastFrame     = false;
        bool _hasLastSysSample = false;
    };

} // namespace Shattered4D
