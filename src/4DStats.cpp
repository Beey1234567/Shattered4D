#include "4DStats.hh"
#include <algorithm>
#include <cmath>
#include <mach/mach.h>
#include <CoreFoundation/CoreFoundation.h>
#include <IOKit/IOKitLib.h>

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

        // Sample CPU, GPU, and RAM ~4 times per second so telemetry adds zero overhead
        if (!_hasLastSysSample || std::chrono::duration<double>(now - _lastSysSample).count() >= 0.25) {
            sampleSystemMetrics();
            _lastSysSample = now;
            _hasLastSysSample = true;
        }

        if (_baseVerts.empty()) return;

        std::vector<simd_float4> rotated(_baseVerts.size());
        double maxRelError = 0.0;

        for (size_t i = 0; i < _baseVerts.size(); ++i) {
            rotated[i] = Math4D::rotate(_baseVerts[i], rot);
            if (_baseRadius[i] > 1e-6f) {
                double r   = simd_length(rotated[i]);
                double err = std::abs(r - _baseRadius[i]) / _baseRadius[i];
                maxRelError = std::max(maxRelError, err);
            }
        }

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

    void StatsTracker4D::sampleSystemMetrics() {
        // 1. Multi-Core CPU Usage (100% = 1 full core, 200% = 2 full cores)
        thread_act_array_t threadList = nullptr;
        mach_msg_type_number_t threadCount = 0;
        if (task_threads(mach_task_self(), &threadList, &threadCount) == KERN_SUCCESS) {
            double totalCpu = 0.0;
            for (mach_msg_type_number_t i = 0; i < threadCount; ++i) {
                thread_basic_info_data_t info;
                mach_msg_type_number_t infoCount = THREAD_BASIC_INFO_COUNT;
                if (thread_info(threadList[i], THREAD_BASIC_INFO, reinterpret_cast<thread_info_t>(&info), &infoCount) == KERN_SUCCESS) {
                    if (!(info.flags & TH_FLAGS_IDLE)) {
                        totalCpu += (static_cast<double>(info.cpu_usage) / TH_USAGE_SCALE) * 100.0;
                    }
                }
                mach_port_deallocate(mach_task_self(), threadList[i]);
            }
            vm_deallocate(mach_task_self(), reinterpret_cast<vm_address_t>(threadList), threadCount * sizeof(thread_t));
            _stats.cpuUsagePct = totalCpu;
        }

        // 2. Physical RAM Footprint (MB)
        task_vm_info_data_t vmInfo;
        mach_msg_type_number_t vmCount = TASK_VM_INFO_COUNT;
        if (task_info(mach_task_self(), TASK_VM_INFO, reinterpret_cast<task_info_t>(&vmInfo), &vmCount) == KERN_SUCCESS) {
            _stats.ramUsageMB = static_cast<double>(vmInfo.phys_footprint) / (1024.0 * 1024.0);
        }

        // 3. Hardware GPU Utilization (%) via IOKit IOAccelerator
        io_iterator_t iterator = 0;
        CFMutableDictionaryRef matchDict = IOServiceMatching("IOAccelerator");
        if (matchDict && IOServiceGetMatchingServices(kIOMainPortDefault, matchDict, &iterator) == KERN_SUCCESS) {
            io_registry_entry_t entry = 0;
            double maxGpuPct = 0.0;
            while ((entry = IOIteratorNext(iterator)) != 0) {
                CFMutableDictionaryRef props = nullptr;
                if (IORegistryEntryCreateCFProperties(entry, &props, kCFAllocatorDefault, 0) == KERN_SUCCESS && props) {
                    auto perfStats = static_cast<CFDictionaryRef>(CFDictionaryGetValue(props, CFSTR("PerformanceStatistics")));
                    if (perfStats && CFGetTypeID(perfStats) == CFDictionaryGetTypeID()) {
                        CFNumberRef utilNum = static_cast<CFNumberRef>(CFDictionaryGetValue(perfStats, CFSTR("Device Utilization %")));
                        if (!utilNum) {
                            utilNum = static_cast<CFNumberRef>(CFDictionaryGetValue(perfStats, CFSTR("GPU Activity(%)")));
                        }
                        if (utilNum && CFGetTypeID(utilNum) == CFNumberGetTypeID()) {
                            double val = 0.0;
                            CFNumberGetValue(utilNum, kCFNumberDoubleType, &val);
                            maxGpuPct = std::max(maxGpuPct, val);
                        }
                    }
                    CFRelease(props);
                }
                IOObjectRelease(entry);
            }
            IOObjectRelease(iterator);
            _stats.gpuUsagePct = maxGpuPct;
        }
    }

    size_t StatsTracker4D::estimatePolygons(size_t v, size_t e) {
        if (v == 16 && e == 32) return 24;
        return (e > v) ? (e - v) : 0;
    }

} // namespace Shattered4D
