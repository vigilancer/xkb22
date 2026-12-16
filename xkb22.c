#include <Carbon/Carbon.h>
#include <stdio.h>
#include <string.h>

static int cstr(CFTypeRef value, char *buf, size_t n) {
    if (!value) {
        buf[0] = '\0';
        return 1;
    }
    return CFStringGetCString((CFStringRef)value, buf, (CFIndex)n, kCFStringEncodingUTF8);
}

int main(void) {
    char currentID[1024];

    currentID[0] = '\0';
    TISInputSourceRef current = TISCopyCurrentKeyboardInputSource();
    if (current) {
        if (!cstr(TISGetInputSourceProperty(current, kTISPropertyInputSourceID), currentID, sizeof currentID)) {
            CFRelease(current);
            fprintf(stderr, "input source id does not fit\n");
            return 1;
        }
        CFRelease(current);
    }

    CFArrayRef sources = TISCreateInputSourceList(NULL, false);
    if (!sources)
        return 1;

    CFIndex count = CFArrayGetCount(sources);
    for (CFIndex i = 0; i < count; i++) {
        TISInputSourceRef source = (TISInputSourceRef)CFArrayGetValueAtIndex(sources, i);
        CFTypeRef type = TISGetInputSourceProperty(source, kTISPropertyInputSourceType);
        if (!type || !CFEqual(type, kTISTypeKeyboardLayout))
            continue;

        char id[1024], name[1024];
        if (!cstr(TISGetInputSourceProperty(source, kTISPropertyInputSourceID), id, sizeof id) ||
            !cstr(TISGetInputSourceProperty(source, kTISPropertyLocalizedName), name, sizeof name)) {
            CFRelease(sources);
            fprintf(stderr, "input source id does not fit\n");
            return 1;
        }
        if (id[0] == '\0')
            continue;
        printf("%c %s  %s\n", strcmp(id, currentID) == 0 ? '*' : ' ', id, name);
    }

    CFRelease(sources);
    return 0;
}
