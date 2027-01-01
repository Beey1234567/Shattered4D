#pragma once

#import <Cocoa/Cocoa.h>
#include "4DStats.hh"

NS_ASSUME_NONNULL_BEGIN

@interface StatsHUD : NSView

- (instancetype)init;
- (void)updateWithStats:(const Shattered4D::SimulationStats &)states;

@end

NS_ASSUME_NONNULL_END