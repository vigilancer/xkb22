
#import <Foundation/Foundation.h>
#import <Carbon/Carbon.h>

int main(void) {
    int ret = 0;
    @autoreleasepool {
        NSString *inputSource = @"ae.keyboardlayout.clavier.englishcdh";
        NSDictionary *filter = [NSDictionary dictionaryWithObject:inputSource forKey:(NSString *)kTISPropertyInputSourceID];
        CFArrayRef keyboards = TISCreateInputSourceList((__bridge CFDictionaryRef)filter, false);
        if (keyboards) {
            TISInputSourceRef selected = (TISInputSourceRef)CFArrayGetValueAtIndex(keyboards, 0);
            ret = TISSelectInputSource(selected);
            CFRelease(keyboards);
        } else {
            ret = 1;
        }
    }
    return ret;
}
