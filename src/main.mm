#import "main.hh"
#import "RegisterTitle.hh"
#import <Metal/Metal.h>
#import <MetalKit/MetalKit.h>

// Forward declaration for Simulation.mm to register its screens
extern void registerSimulationScreens();

@implementation AppDelegate

- (void)applicationDidFinishLaunching:(NSNotification *)notification {
    NSRect frame = NSMakeRect(0, 0, 900, 750);
    NSWindowStyleMask style = NSWindowStyleMaskTitled |
                              NSWindowStyleMaskClosable |
                              NSWindowStyleMaskMiniaturizable |
                              NSWindowStyleMaskResizable;

    self.window = [[NSWindow alloc] initWithContentRect:frame
                                              styleMask:style
                                                backing:NSBackingStoreBuffered
                                                  defer:NO];
    [self.window setTitle:[NSString stringWithFormat:@"Shattered4D v%s", Shattered4D::kAppVersion]];
    [self.window center];

    [self setupMenuBar];

    // Bind RegisterTitle callback: main.mm ONLY renders when a registered screen triggers
    auto &registry = Shattered4D::RegisterTitle::instance();
    registry.setOnScreenChange([self](const std::string &screenName, NSView *screenView) {
        if (screenView == nil) return;

        // Replace the window's contentView so ONLY this screen renders
        [self.window setContentView:screenView];
        [self.window makeFirstResponder:screenView];

        NSString *title = [NSString stringWithFormat:@"Shattered4D v%s — %s",
                           Shattered4D::kAppVersion, screenName.c_str()];
        [self.window setTitle:title];
    });

    // Let Simulation.mm register its screens into RegisterTitle
    registerSimulationScreens();

    // Open the initial "Simulation" screen if registered
    [self switchToScreen:"Simulation"];

    [self.window makeKeyAndOrderFront:nil];
}

- (BOOL)switchToScreen:(const std::string &)screenName {
    auto &registry = Shattered4D::RegisterTitle::instance();
    if (!registry.isRegistered(screenName)) {
        NSLog(@"[Shattered4D] Ignored screen request: '%s' is not registered.", screenName.c_str());
        return NO;
    }

    NSRect contentFrame = [self.window.contentView bounds];
    if (NSIsEmptyRect(contentFrame)) {
        contentFrame = NSMakeRect(0, 0, 900, 750);
    }

    return registry.openScreen(screenName, contentFrame) ? YES : NO;
}

- (void)setupMenuBar {
    NSMenu *mainMenu = [[NSMenu alloc] init];
    NSMenuItem *appMenuItem = [[NSMenuItem alloc] init];
    [mainMenu addItem:appMenuItem];

    NSMenu *appMenu = [[NSMenu alloc] init];
    NSMenuItem *simItem = [[NSMenuItem alloc] initWithTitle:@"Simulation"
                                                     action:@selector(menuOpenSimulation:)
                                              keyEquivalent:@"1"];
    [simItem setTarget:self];
    [appMenu addItem:simItem];

    [appMenu addItem:[NSMenuItem separatorItem]];

    NSMenuItem *quitItem = [[NSMenuItem alloc] initWithTitle:@"Quit Shattered4D"
                                                      action:@selector(terminate:)
                                               keyEquivalent:@"q"];
    [appMenu addItem:quitItem];
    [appMenuItem setSubmenu:appMenu];

    [NSApp setMainMenu:mainMenu];
}

- (void)menuOpenSimulation:(id)sender {
    [self switchToScreen:"Simulation"];
}

- (BOOL)applicationShouldTerminateAfterLastWindowClosed:(NSApplication *)sender {
    return YES;
}

@end

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        NSApplication *app = [NSApplication sharedApplication];
        [app setActivationPolicy:NSApplicationActivationPolicyRegular];

        AppDelegate *delegate = [[AppDelegate alloc] init];
        [app setDelegate:delegate];

        [app activateIgnoringOtherApps:YES];
        [app run];
    }
    return 0;
}
