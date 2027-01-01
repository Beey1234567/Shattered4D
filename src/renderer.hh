#pragma once

#import <Cocoa/Cocoa.h>
#include "SelectScreen.hh"

extern void registerSimulationScreens();

namespace Shattered4D {
    void setActivePolytope(PolytopeType type);
    PolytopeType activePolytope();
} // namespace Shattered4D