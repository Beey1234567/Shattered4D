#pragma once

#import <Cocoa/Cocoa.h>
#include <functional>
#include <string>

namespace Shattered4D {
    enum class PolytopeType {
        Tesseract,
        Hypersphere,
        Pentachoron
    };

    using ShapeSelectedCallback = std::function<void(PolytopeType selectedShape)>;

    void registerSelectScreen(ShapeSelectedCallback onShapeSelected,
                              const std::string& returnScreenName = "Simulation");

    NSButton* attachChangeShapeButton(NSView* parentView);
} // namespace Shattered4D