
#import <Foundation/Foundation.h>
#import <Carbon/Carbon.h>
#import <CoreGraphics/CoreGraphics.h>
#include <stdio.h>

static CFMachPortRef tapPort;

static NSString *fallbackID(NSString *inputSource) {
    if ([inputSource isEqualToString:@"ae.keyboardlayout.clavier.keylayout.EnglishCDH"])
        return @"ae.keyboardlayout.clavier.englishcdh";
    return nil;
}

static void selectSource(NSString *inputSource) {
    NSDictionary *filter = [NSDictionary dictionaryWithObject:inputSource forKey:(NSString *)kTISPropertyInputSourceID];
    CFArrayRef keyboards = TISCreateInputSourceList((__bridge CFDictionaryRef)filter, false);
    if (keyboards && CFArrayGetCount(keyboards) > 0)
        TISSelectInputSource((TISInputSourceRef)CFArrayGetValueAtIndex(keyboards, 0));
    if (keyboards)
        CFRelease(keyboards);
}

// shortcut: only English flips to the plist id, add Russian's plist id if .keylayout.RussianLemos disappears
static void selectLayout(NSString *inputSource) {
    @autoreleasepool {
        selectSource(inputSource);
        NSString *fallback = fallbackID(inputSource);
        if (fallback)
            selectSource(fallback);
    }
}

// F-keys also set the fn flag. Hyper is Command+Option+Control+Shift.
static const CGEventFlags kHyper =
    kCGEventFlagMaskCommand | kCGEventFlagMaskAlternate | kCGEventFlagMaskControl | kCGEventFlagMaskShift;

static NSString *layoutForChord(CGKeyCode key, CGEventFlags flags, int64_t repeat) {
    if ((flags & kHyper) != kHyper || repeat != 0)
        return nil;
    if (key == kVK_F19)
        return @"ae.keyboardlayout.clavier.keylayout.EnglishCDH";
    if (key == kVK_F18)
        return @"ae.keyboardlayout.clavier.keylayout.RussianLemos";
    return nil;
}

static CGEventRef onKey(CGEventTapProxy proxy, CGEventType type, CGEventRef event, void *userInfo) {
    (void)proxy;
    (void)userInfo;
    if (type == kCGEventTapDisabledByTimeout || type == kCGEventTapDisabledByUserInput) {
        if (tapPort)
            CGEventTapEnable(tapPort, true);
        return event;
    }
    if (type == kCGEventKeyDown) {
        CGKeyCode key = (CGKeyCode)CGEventGetIntegerValueField(event, kCGKeyboardEventKeycode);
        NSString *layout = layoutForChord(key, CGEventGetFlags(event), CGEventGetIntegerValueField(event, kCGKeyboardEventAutorepeat));
        if (layout)
            selectLayout(layout);
    }
    return event;
}

int main(void) {
    if (!CGPreflightListenEventAccess())
        CGRequestListenEventAccess();

    tapPort = CGEventTapCreate(kCGSessionEventTap, kCGHeadInsertEventTap,
        kCGEventTapOptionListenOnly, CGEventMaskBit(kCGEventKeyDown), onKey, NULL);
    if (!tapPort) {
        fprintf(stderr, "Input Monitoring permission is required\n");
        return 1;
    }

    CFRunLoopSourceRef source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tapPort, 0);
    if (!source)
        return 1;
    CFRunLoopAddSource(CFRunLoopGetCurrent(), source, kCFRunLoopCommonModes);
    CFRelease(source);
    CGEventTapEnable(tapPort, true);
    CFRunLoopRun();
    return 0;
}
