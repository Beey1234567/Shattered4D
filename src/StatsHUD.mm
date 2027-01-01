#import "StatsHUD.hh"

@implementation StatsHUD {
    NSTextField *_label;
}

- (instancetype)init {
    if ((self = [super initWithFrame:NSZeroRect])) {
        self.translatesAutoresizingMaskIntoConstraints = NO;
        self.wantsLayer = YES;

        // Slightly transparent dark gray background with sharp 0px corners
        self.layer.backgroundColor = [[NSColor colorWithWhite:0.14 alpha:0.62] CGColor];
        self.layer.borderColor = [[NSColor colorWithWhite:0.32 alpha:0.55] CGColor];
        self.layer.borderWidth = 1.0;
        self.layer.cornerRadius = 0.0;

        _label = [NSTextField labelWithString:@""];
        _label.translatesAutoresizingMaskIntoConstraints = NO;
        _label.font = [NSFont monospacedSystemFontOfSize:11.0 weight:NSFontWeightRegular];
        _label.textColor = [NSColor colorWithWhite:0.88 alpha:0.95];
        _label.alignment = NSTextAlignmentLeft;
        _label.maximumNumberOfLines = 0;

        // Ensure the HUD shrinks/grows to wrap the text list cleanly
        [_label setContentHuggingPriority:NSLayoutPriorityRequired forOrientation:NSLayoutConstraintOrientationHorizontal];
        [_label setContentHuggingPriority:NSLayoutPriorityRequired forOrientation:NSLayoutConstraintOrientationVertical];

        [self addSubview:_label];

        // Exact 8px padding on all four sides so frame size == list size + 8px padding
        [NSLayoutConstraint activateConstraints:@[
            [_label.topAnchor constraintEqualToAnchor:self.topAnchor constant:8.0],
            [_label.bottomAnchor constraintEqualToAnchor:self.bottomAnchor constant:-8.0],
            [_label.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:8.0],
            [_label.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-8.0]
        ]];
    }
    return self;
}

// Pass clicks straight through so the HUD never intercepts window/view input
- (NSView *)hitTest:(NSPoint)point {
    return nil;
}

- (void)updateWithStats:(const Shattered4D::SimulationStats &)s {
    NSString *listText = [NSString stringWithFormat:
        @"TPS: %.1f\n"
         "FPS: %.1f\n"
         "4D POS: (%.2f, %.2f, %.2f, %.2f)\n"
         "4D ACCURACY: %.4f%%\n"
         "VERTICES: %zu\n"
         "EDGES: %zu\n"
         "POLYGONS: %zu",
        s.tps,
        s.fps,
        s.position4D.x, s.position4D.y, s.position4D.z, s.position4D.w,
        s.shapeAccuracyPct,
        s.vertexCount,
        s.edgeCount,
        s.polygonCount
    ];
    [_label setStringValue:listText];
}

@end
