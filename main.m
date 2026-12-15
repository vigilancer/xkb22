
#import <Foundation/Foundation.h>
#import <Carbon/Carbon.h>
#import <CoreGraphics/CoreGraphics.h>
#include <assert.h>
#include <stdio.h>

static CFMachPortRef tapPort;

static void selectEnglishCDH(void) {
    @autoreleasepool {
        NSString *inputSource = @"ae.keyboardlayout.clavier.englishcdh";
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

// F-keys also set the fn flag; the chord is Command+F12.
static int isCmdF12(CGKeyCode key, CGEventFlags flags, int64_t repeat) {
    CGEventFlags mods = flags & (kCGEventFlagMaskCommand | kCGEventFlagMaskShift | kCGEventFlagMaskAlternate | kCGEventFlagMaskControl);
    return key == kVK_F12 && mods == kCGEventFlagMaskCommand && repeat == 0;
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
        if (isCmdF12(key, CGEventGetFlags(event), CGEventGetIntegerValueField(event, kCGKeyboardEventAutorepeat)))
            selectEnglishCDH();
    }
    return event;
}

int main(void) {
    assert(isCmdF12(kVK_F12, kCGEventFlagMaskCommand, 0));
    assert(!isCmdF12(kVK_F12, kCGEventFlagMaskCommand | kCGEventFlagMaskShift, 0));
    assert(!isCmdF12(kVK_F12, 0, 0));
    assert(!isCmdF12(kVK_F12, kCGEventFlagMaskCommand, 1));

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
