#import "SidebarAddress.h"

// The pane being typed in, or the first one: a split window has a toolbar for each page.
NSView *DPToolbarFor(NSWindow *window) {
    NSView *first = nil;
    NSResponder *responder = window.firstResponder;
    for (NSView *bar in DPFindViews(DPDiaToolbar)) {
        if (bar.window != window || bar.hiddenOrHasHiddenAncestor) continue;
        first = first ?: bar;
        if ([responder isKindOfClass:NSView.class] && [(NSView *)responder isDescendantOf:bar.superview]) return bar;
    }
    return first;
}

NSString *DPToolbarAddress(NSView *toolbar) {
    NSView *field = DPFindView(toolbar, ^BOOL(NSView *view) { return DPIsKind(view, DPDiaAddressField); });
    NSTextView *text = (NSTextView *)DPFindView(field, ^BOOL(NSView *view) { return [view isKindOfClass:NSTextView.class]; });
    return text.string ?: @"";
}

NSView *DPToolbarControl(NSView *toolbar, NSString *label) {
    return DPFindView(toolbar, ^BOOL(NSView *view) { return DPHasLabel(view, label); });
}

BOOL DPToolbarControlEnabled(NSView *control) {
    return [control isKindOfClass:NSControl.class] ? ((NSControl *)control).enabled : control != nil;
}

void DPPressToolbarControl(NSView *control) {
    if (![control accessibilityPerformPress] && [control isKindOfClass:NSControl.class]) [(NSControl *)control performClick:nil];
}

static NSMenuItem *DPItemWhere(NSMenu *menu, BOOL (^matches)(NSMenuItem *item)) {
    for (NSMenuItem *item in menu.itemArray) {
        NSMenuItem *found = matches(item) ? item : DPItemWhere(item.submenu, matches);
        if (found) return found;
    }
    return nil;
}

static void DPPerformItemWhere(NSWindow *window, BOOL (^matches)(NSMenuItem *item)) {
    [window makeKeyAndOrderFront:nil];
    NSMenuItem *item = DPItemWhere(NSApp.mainMenu, matches);
    if (item) [item.menu performActionForItemAtIndex:[item.menu indexOfItem:item]];
    else NSBeep();
}

// ⌘L, which opens Dia's command bar with the page's address in it; DPInstallSidebarCommandBar moves it over the pill.
void DPEditAddress(NSWindow *window) {
    DPPerformItemWhere(window, ^BOOL(NSMenuItem *item) {
        return [item.keyEquivalent isEqualToString:@"l"] && item.keyEquivalentModifierMask == NSEventModifierFlagCommand;
    });
}

static BOOL DPIsCopyURL(NSMenuItem *item) { return item.action == NSSelectorFromString(@"copyCurrentURL:"); }

// Dia's Copy URL, which copies the page's whole address; the pill shows only part of it.
void DPCopyAddress(NSWindow *window) { DPPerformItemWhere(window, ^BOOL(NSMenuItem *item) { return DPIsCopyURL(item); }); }

// Whether Dia's Copy URL is enabled, asked the way AppKit asks before showing the menu. Dia turns it off on a new tab.
BOOL DPCanCopyAddress(void) {
    NSMenuItem *item = DPItemWhere(NSApp.mainMenu, ^BOOL(NSMenuItem *candidate) { return DPIsCopyURL(candidate); });
    if (!item || !item.menu.autoenablesItems) return item.enabled;
    id target = [NSApp targetForAction:item.action to:item.target from:item];
    if (!target) return NO;
    return ![target respondsToSelector:@selector(validateMenuItem:)] || [target validateMenuItem:item];
}
