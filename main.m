
#import <Foundation/Foundation.h>
#import <Carbon/Carbon.h>
#import <CoreGraphics/CoreGraphics.h>
#include <assert.h>
#include <stdio.h>

static CFMachPortRef tapPort;

static void selectLayout(NSString *inputSource) {
    @autoreleasepool {
        NSDictionary *filter = [NSDictionary dictionaryWithObject:inputSource forKey:(NSString *)kTISPropertyInputSourceID];
        CFArrayRef keyboards = TISCreateInputSourceList((__bridge CFDictionaryRef)filter, false);
        if (keyboards && CFArrayGetCount(keyboards) > 0) {
            TISInputSourceRef selected = (TISInputSourceRef)CFArrayGetValueAtIndex(keyboards, 0);
            TISSelectInputSource(selected);
        }
        if (keyboards)
            CFRelease(keyboards);
    }
}

// F-keys also set the fn flag. Hyper is Command+Option+Control+Shift.
static const CGEventFlags kHyper =
    kCGEventFlagMaskCommand | kCGEventFlagMaskAlternate | kCGEventFlagMaskControl | kCGEventFlagMaskShift;

static NSString *layoutForChord(CGKeyCode key, CGEventFlags flags, int64_t repeat) {
    if ((flags & kHyper) != kHyper || repeat != 0)
        return nil;
    if (key == kVK_F18)
        return @"ae.keyboardlayout.clavier.englishcdh";
    if (key == kVK_F19)
        return @"ae.keyboardlayout.clavier.russianlemos";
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
    assert([layoutForChord(kVK_F18, kHyper, 0) isEqualToString:@"ae.keyboardlayout.clavier.englishcdh"]);
    assert([layoutForChord(kVK_F19, kHyper, 0) isEqualToString:@"ae.keyboardlayout.clavier.russianlemos"]);
    assert([layoutForChord(kVK_F18, kHyper | kCGEventFlagMaskSecondaryFn, 0) isEqualToString:@"ae.keyboardlayout.clavier.englishcdh"]);
    assert(layoutForChord(kVK_F18, kHyper & ~kCGEventFlagMaskShift, 0) == nil);
    assert(layoutForChord(kVK_F19, kHyper, 1) == nil);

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
