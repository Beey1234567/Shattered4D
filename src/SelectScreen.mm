#import "SelectScreen.hh"
#import "RegisterTitle.hh"

@interface MonochromeSquareButton : NSButton
@end

@implementation MonochromeSquareButton

- (instancetype)initWithTitle:(NSString *)title {
    if ((self = [super initWithFrame:NSZeroRect])) {
        self.translatesAutoresizingMaskIntoConstraints = NO;
        self.bordered = NO;
        self.wantsLayer = YES;
        self.title = title;
        self.font = [NSFont monospacedSystemFontOfSize:11.0 weight:NSFontWeightMedium];
        self.alignment = NSTextAlignmentCenter;

        // Gray fill, solid black 1px outline, 0px sharp corners
        self.layer.backgroundColor = [[NSColor colorWithWhite:0.55 alpha:0.90] CGColor];
        self.layer.borderColor = [[NSColor blackColor] CGColor];
        self.layer.borderWidth = 1.0;
        self.layer.cornerRadius = 0.0;

        // Dark gray text
        NSDictionary *attrs = @{
            NSForegroundColorAttributeName: [NSColor darkGrayColor],
            NSFontAttributeName: self.font
        };
        self.attributedTitle = [[NSAttributedString alloc] initWithString:title attributes:attrs];
    }
    return self;
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    self.layer.backgroundColor = highlighted
        ? [[NSColor colorWithWhite:0.45 alpha:0.95] CGColor]
        : [[NSColor colorWithWhite:0.55 alpha:0.90] CGColor];
}

@end

// --- Bottom-Left "Change" Button Helper ---

@interface ChangeButtonHandler : NSObject
@end

@implementation ChangeButtonHandler
+ (void)onChangeClicked:(id)sender {
    NSView *btn = (NSView *)sender;
    NSRect frame = btn.window ? [btn.window.contentView bounds] : NSMakeRect(0, 0, 900, 750);
    Shattered4D::RegisterTitle::instance().openScreen("SelectScreen", frame);
}
@end

// --- Full Polytope Selection Screen ---

@interface SelectScreenView : NSView
- (instancetype)initWithFrame:(NSRect)frameRect
                     callback:(Shattered4D::ShapeSelectedCallback)callback
                 returnScreen:(std::string)returnScreen;
@end

@implementation SelectScreenView {
    Shattered4D::ShapeSelectedCallback _onShapeSelected;
    std::string _returnScreen;
}

- (instancetype)initWithFrame:(NSRect)frameRect
                     callback:(Shattered4D::ShapeSelectedCallback)callback
                 returnScreen:(std::string)returnScreen {
    if ((self = [super initWithFrame:frameRect])) {
        _onShapeSelected = std::move(callback);
        _returnScreen = std::move(returnScreen);

        self.wantsLayer = YES;
        self.layer.backgroundColor = [[NSColor colorWithWhite:0.06 alpha:1.0] CGColor];

        NSTextField *header = [NSTextField labelWithString:@"SELECT 4D POLYTOPE"];
        header.translatesAutoresizingMaskIntoConstraints = NO;
        header.font = [NSFont monospacedSystemFontOfSize:13.0 weight:NSFontWeightSemibold];
        header.textColor = [NSColor colorWithWhite:0.78 alpha:1.0];

        // Column container sorted in exact order: Tesseract first, then Hypersphere
        NSStackView *column = [[NSStackView alloc] init];
        column.translatesAutoresizingMaskIntoConstraints = NO;
        column.orientation = NSUserInterfaceLayoutOrientationVertical;
        column.alignment = NSLayoutAttributeCenterX;
        column.spacing = 10.0;

        MonochromeSquareButton *tesseractBtn = [[MonochromeSquareButton alloc] initWithTitle:@"Tesseract"];
        tesseractBtn.target = self;
        tesseractBtn.action = @selector(selectTesseract:);

        MonochromeSquareButton *hypersphereBtn = [[MonochromeSquareButton alloc] initWithTitle:@"Hypersphere"];
        hypersphereBtn.target = self;
        hypersphereBtn.action = @selector(selectHypersphere:);

        MonochromeSquareButton *pentachoronBtn = [[MonochromeSquareButton alloc] initWithTitle:@"Pentachoron"];
        pentachoronBtn.target = self;
        pentachoronBtn.action = @selector(selectPentachoron:);

        [column addArrangedSubview:header];
        [column addArrangedSubview:tesseractBtn];
        [column addArrangedSubview:hypersphereBtn];
        [column addArrangedSubview:pentachoronBtn];

        [self addSubview:column];

        [NSLayoutConstraint activateConstraints:@[
            [column.centerXAnchor constraintEqualToAnchor:self.centerXAnchor],
            [column.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],

            [tesseractBtn.widthAnchor constraintEqualToConstant:180.0],
            [tesseractBtn.heightAnchor constraintEqualToConstant:30.0],
            [hypersphereBtn.widthAnchor constraintEqualToConstant:180.0],
            [hypersphereBtn.heightAnchor constraintEqualToConstant:30.0],
            [pentachoronBtn.widthAnchor constraintEqualToConstant:180.0],
            [pentachoronBtn.heightAnchor constraintEqualToConstant:30.0]
        ]];
    }
    return self;
}

- (void)finishSelection:(Shattered4D::PolytopeType)type {
    if (_onShapeSelected) {
        _onShapeSelected(type);
    }
    NSRect frame = self.window ? [self.window.contentView bounds] : self.bounds;
    Shattered4D::RegisterTitle::instance().openScreen(_returnScreen, frame);
}

- (void)selectTesseract:(id)sender {
    [self finishSelection:Shattered4D::PolytopeType::Tesseract];
}

- (void)selectHypersphere:(id)sender {
    [self finishSelection:Shattered4D::PolytopeType::Hypersphere];
}

-(void)selectPentachoron:(id)sender {
    [self finishSelection:Shattered4D::PolytopeType::Pentachoron];
}

@end

namespace Shattered4D {

    void registerSelectScreen(ShapeSelectedCallback onShapeSelected,
                              const std::string& returnScreenName) {
        RegisterTitle::instance().registerScreen("SelectScreen",
            [onShapeSelected, returnScreenName](NSRect frame) -> NSView* {
                return [[SelectScreenView alloc] initWithFrame:frame
                                                      callback:onShapeSelected
                                                  returnScreen:returnScreenName];
            });
    }

    NSButton* attachChangeShapeButton(NSView* parentView) {
        MonochromeSquareButton *btn = [[MonochromeSquareButton alloc] initWithTitle:@"Change"];
        btn.target = [ChangeButtonHandler class];
        btn.action = @selector(onChangeClicked:);

        [parentView addSubview:btn];

        // Pinned to bottom-left with exact 4px padding from window edges
        [NSLayoutConstraint activateConstraints:@[
            [btn.leadingAnchor constraintEqualToAnchor:parentView.leadingAnchor constant:4.0],
            [btn.bottomAnchor constraintEqualToAnchor:parentView.bottomAnchor constant:-4.0],
            [btn.widthAnchor constraintEqualToConstant:68.0],
            [btn.heightAnchor constraintEqualToConstant:24.0]
        ]];

        return btn;
    }

} // namespace Shattered4D
