#pragma once

#import <Cocoa/Cocoa.h>
#import <Metal/Metal.h>
#import <MetalKit/MetalKit.h>
#include "DepthStyle4D.hh"

@interface MetalWireframeView : MTKView <MTKViewDelegate>

- (void)submitFrame:(const Shattered4D::StyledFrame2D&)frame;

@end