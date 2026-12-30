#pragma once

#import <Cocoa/Cocoa.h>
#include <string>

namespace Shattered4D {
    inline constexpr const char* kAppVersion = "1.0.0";
}

@interface AppDelegate : NSObject <NSApplicationDelegate>

@property (strong, nonatomic) NSWindow *window;

- (BOOL)switchToScreen:(const std::string &)screenName;

@end