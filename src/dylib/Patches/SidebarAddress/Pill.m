#import "SidebarAddress.h"
#import "Patches/LittleDia/LittleDia.h"

static const CGFloat DPPillTextInset = 10, DPCopySize = 24, DPCopyInset = 3, DPCopiedSeconds = 1.2;

static NSImage *DPPillSymbol(NSString *name, NSString *label) {
    NSImageSymbolConfiguration *config = [NSImageSymbolConfiguration configurationWithPointSize:13 weight:NSFontWeightSemibold];
    return [[NSImage imageWithSystemSymbolName:name accessibilityDescription:label] imageWithSymbolConfiguration:config];
}

@interface DPSidebarPill : NSView
@property (nonatomic) NSTextField *label;
@property (nonatomic) NSButton *linkButton;
@property (nonatomic) NSUInteger copied;
@property (nonatomic) BOOL hovered;
@end

@implementation DPSidebarPill

- (instancetype)init {
    if (!(self = [super initWithFrame:NSZeroRect])) return nil;
    self.wantsLayer = YES;
    self.layer.cornerRadius = 10;
    self.layer.cornerCurve = kCACornerCurveContinuous;
    self.accessibilityLabel = @"Address";
    _label = [NSTextField labelWithString:@""];
    _label.font = [NSFont systemFontOfSize:13];
    _label.lineBreakMode = NSLineBreakByTruncatingTail;
    [self addSubview:_label];
    __weak DPSidebarPill *weak = self;
    _linkButton = DPMakeBarButton(@"link", @"Copy URL", nil, ^{ [weak copyURL]; });
    _linkButton.hidden = YES;
    [self addSubview:_linkButton];
    return self;
}

- (void)copyURL {
    DPCopyAddress(self.window);
    NSUInteger copy = ++self.copied;
    self.linkButton.image = DPPillSymbol(@"checkmark", @"Copied");
    __weak DPSidebarPill *weak = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(DPCopiedSeconds * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (weak.copied == copy) weak.linkButton.image = DPPillSymbol(@"link", @"Copy URL");
    });
}

// Copy URL shows while the pointer is over the pill, and only while Dia has an address to copy.
- (void)showLinkButton {
    BOOL shown = self.hovered && DPCanCopyAddress();
    if (self.linkButton.hidden != !shown) {
        self.linkButton.hidden = !shown;
        self.needsLayout = YES;
        [self.window invalidateCursorRectsForView:self];
    }
}

- (BOOL)isFlipped { return YES; }
- (BOOL)acceptsFirstMouse:(NSEvent *)event { return YES; }
- (BOOL)mouseDownCanMoveWindow { return NO; }
- (NSView *)hitTest:(NSPoint)point {
    NSView *hit = [super hitTest:point];
    return !hit || [hit isDescendantOf:self.linkButton] ? hit : self;
}

- (void)resetCursorRects {
    NSRect text = self.bounds, button;
    if (!self.linkButton.hidden) NSDivideRect(self.bounds, &button, &text, NSWidth(self.bounds) - NSMinX(self.linkButton.frame), NSMaxXEdge);
    [self addCursorRect:text cursor:NSCursor.IBeamCursor];
}

- (void)mouseDown:(NSEvent *)event { DPEditAddress(self.window); }

- (void)updateTrackingAreas {
    for (NSTrackingArea *area in self.trackingAreas) [self removeTrackingArea:area];
    [self addTrackingArea:[[NSTrackingArea alloc] initWithRect:NSZeroRect
        options:NSTrackingMouseEnteredAndExited | NSTrackingActiveInKeyWindow | NSTrackingInVisibleRect owner:self userInfo:nil]];
    [super updateTrackingAreas];
}

- (void)mouseEntered:(NSEvent *)event { self.hovered = YES; self.needsDisplay = YES; [self showLinkButton]; }
- (void)mouseExited:(NSEvent *)event { self.hovered = NO; self.needsDisplay = YES; [self showLinkButton]; }

- (BOOL)wantsUpdateLayer { return YES; }

// Here, not when the hover changes: labelColor has to be resolved again when the appearance changes.
- (void)updateLayer {
    self.layer.backgroundColor = [NSColor.labelColor colorWithAlphaComponent:self.hovered ? 0.12 : 0.07].CGColor;
}

- (void)layout {
    [super layout];
    CGFloat height = ceil(self.label.intrinsicContentSize.height);
    self.linkButton.frame = NSMakeRect(NSWidth(self.bounds) - DPCopyInset - DPCopySize, round((NSHeight(self.bounds) - DPCopySize) / 2), DPCopySize, DPCopySize);
    CGFloat right = self.linkButton.hidden ? NSWidth(self.bounds) - DPPillTextInset : NSMinX(self.linkButton.frame) - DPCopyInset;
    self.label.frame = NSMakeRect(DPPillTextInset, round((NSHeight(self.bounds) - height) / 2), MAX(0, right - DPPillTextInset), height);
}

- (void)refresh {
    NSString *address = DPToolbarAddress(DPToolbarFor(self.window));
    [self showLinkButton];
    NSString *shown = address.length ? address : @"Search or enter address";
    if (![self.label.stringValue isEqualToString:shown]) self.label.stringValue = shown;
    NSColor *color = address.length ? NSColor.labelColor : NSColor.secondaryLabelColor;
    if (![self.label.textColor isEqual:color]) self.label.textColor = color;
    self.toolTip = address.length ? address : nil;
}

@end

NSView *DPMakeSidebarPill(void) { return [DPSidebarPill new]; }
BOOL DPIsSidebarPill(NSView *view) { return [view isKindOfClass:DPSidebarPill.class]; }
void DPRefreshSidebarPill(NSView *pill) { if (DPIsSidebarPill(pill)) [(DPSidebarPill *)pill refresh]; }
