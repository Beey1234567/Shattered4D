#include "4DStats.hh"
#include <algorithm>
#include <cmath>

namespace Shattered4D {

    void StatsTracker4D::bindMesh(const Polytope4D& mesh, size_t explicitPolygonCount) {
        _baseVerts = mesh.vertices;
        _edges = mesh.edges;

        _baseRadius.resize(_baseVerts.size());
        for (size_t i = 0; i < _baseVerts.size(); ++i) {
            _baseRadius[i] = simd_length(_baseVerts[i]);
        }

        _baseEdgeLen.resize(_edges.size());
        for (size_t i = 0; i < _edges.size(); ++i) {
            _baseEdgeLen[i] = simd_length(_baseVerts[_edges[i].first] - _baseVerts[_edges[i].second]);
        }

        _stats.vertexCount = _baseVerts.size();
        _stats.edgeCount   = _edges.size();
        _stats.polygonCount = (explicitPolygonCount > 0)
            ? explicitPolygonCount
            : estimatePolygons(_stats.vertexCount, _stats.edgeCount);
    }

    void StatsTracker4D::recordTick(const Rotation4D& rot) {
        using clock = std::chrono::steady_clock;
        auto now = clock::now();
        if (_hasLastTick) {
            double dt = std::chrono::duration<double>(now - _lastTick).count();
            if (dt > 0.0) {
                double instantTPS = 1.0 / dt;
                _stats.tps = (_stats.tps == 0.0) ? instantTPS : (_stats.tps * 0.9 + instantTPS * 0.1);
            }
        }
        _lastTick = now;
        _hasLastTick = true;

        if (_baseVerts.empty()) return;

        std::vector<simd_float4> rotated(_baseVerts.size());
        double maxRelError = 0.0;

        // Verify 4D radial norm preservation across all vertices
        for (size_t i = 0; i < _baseVerts.size(); ++i) {
            rotated[i] = Math4D::rotate(_baseVerts[i], rot);
            if (_baseRadius[i] > 1e-6f) {
                double r   = simd_length(rotated[i]);
                double err = std::abs(r - _baseRadius[i]) / _baseRadius[i];
                maxRelError = std::max(maxRelError, err);
            }
        }

        // Verify 4D edge-length preservation across all edges
        for (size_t i = 0; i < _edges.size(); ++i) {
            if (_baseEdgeLen[i] > 1e-6f) {
                double len = simd_length(rotated[_edges[i].first] - rotated[_edges[i].second]);
                double err = std::abs(len - _baseEdgeLen[i]) / _baseEdgeLen[i];
                maxRelError = std::max(maxRelError, err);
            }
        }

        _stats.position4D       = rotated[0];
        _stats.shapeAccuracyPct = std::clamp((1.0 - maxRelError) * 100.0, 0.0, 100.0);
    }

    void StatsTracker4D::recordFrame() {
        using clock = std::chrono::steady_clock;
        auto now = clock::now();
        if (_hasLastFrame) {
            double dt = std::chrono::duration<double>(now - _lastFrame).count();
            if (dt > 0.0) {
                double instantFPS = 1.0 / dt;
                _stats.fps = (_stats.fps == 0.0) ? instantFPS : (_stats.fps * 0.9 + instantFPS * 0.1);
            }
        }
        _lastFrame = now;
        _hasLastFrame = true;
    }

    size_t StatsTracker4D::estimatePolygons(size_t v, size_t e) {
        if (v == 16 && e == 32) return 24; // Tesseract has 24 square 2D faces
        return (e > v) ? (e - v) : 0;
    }

} // namespace Shattered4D
