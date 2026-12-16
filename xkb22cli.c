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

static int flag(CFTypeRef value) {
    return value && CFGetTypeID(value) == CFBooleanGetTypeID() && CFBooleanGetValue((CFBooleanRef)value);
}

static int isKeyboardLayout(TISInputSourceRef source) {
    CFTypeRef type = TISGetInputSourceProperty(source, kTISPropertyInputSourceType);
    return type && CFEqual(type, kTISTypeKeyboardLayout);
}

static CFSetRef installedLayoutIDs(void) {
    CFMutableSetRef ids = CFSetCreateMutable(NULL, 0, &kCFCopyStringSetCallBacks);
    CFArrayRef sources = TISCreateInputSourceList(NULL, false);
    if (!sources)
        return ids;
    CFIndex count = CFArrayGetCount(sources);
    for (CFIndex i = 0; i < count; i++) {
        TISInputSourceRef source = (TISInputSourceRef)CFArrayGetValueAtIndex(sources, i);
        CFStringRef id = (CFStringRef)TISGetInputSourceProperty(source, kTISPropertyInputSourceID);
        if (isKeyboardLayout(source) && id)
            CFSetAddValue(ids, id);
    }
    CFRelease(sources);
    return ids;
}

static int selectLayout(const char *layoutID) {
    CFStringRef id = CFStringCreateWithCString(NULL, layoutID, kCFStringEncodingUTF8);
    if (!id)
        return 1;
    const void *keys[] = { kTISPropertyInputSourceID };
    const void *values[] = { id };
    CFDictionaryRef filter = CFDictionaryCreate(NULL, keys, values, 1,
        &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
    CFRelease(id);
    if (!filter)
        return 1;

    CFArrayRef sources = TISCreateInputSourceList(filter, true);
    CFRelease(filter);
    if (!sources || CFArrayGetCount(sources) < 1) {
        if (sources)
            CFRelease(sources);
        fprintf(stderr, "input source not found\n");
        return 1;
    }

    TISInputSourceRef source = (TISInputSourceRef)CFArrayGetValueAtIndex(sources, 0);
    if (!flag(TISGetInputSourceProperty(source, kTISPropertyInputSourceIsEnabled)) &&
        TISEnableInputSource(source) != noErr) {
        CFRelease(sources);
        fprintf(stderr, "cannot enable input source\n");
        return 1;
    }
    OSStatus err = TISSelectInputSource(source);
    CFRelease(sources);
    if (err != noErr) {
        fprintf(stderr, "cannot select input source\n");
        return 1;
    }
    return 0;
}

static void usage(FILE *out) {
    fprintf(out,
        "usage: xkb22cli\n"
        "       xkb22cli installed\n"
        "       xkb22cli all\n"
        "       xkb22cli <layout-id>\n"
        "\n"
        "  xkb22cli            print the current keyboard layout id\n"
        "  installed           enabled keyboard layouts; * marks the current one\n"
        "  all                 every installed input source; + marks ids from installed\n"
        "  <layout-id>         switch to that layout, enabling it when it is off\n");
}

int main(int argc, char **argv) {
    int all = argc == 2 && strcmp(argv[1], "all") == 0;
    int list = argc == 2 && (all || strcmp(argv[1], "installed") == 0);
    if (argc == 2 && (strcmp(argv[1], "-h") == 0 || strcmp(argv[1], "--help") == 0)) {
        usage(stdout);
        return 0;
    }
    if (argc > 2) {
        usage(stderr);
        return 1;
    }
    if (argc == 2 && !list)
        return selectLayout(argv[1]);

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

    CFArrayRef sources = TISCreateInputSourceList(NULL, all);
    if (!sources)
        return 1;
    CFSetRef installedIDs = all ? installedLayoutIDs() : NULL;

    int printed = 0;
    CFIndex count = CFArrayGetCount(sources);
    for (CFIndex i = 0; i < count; i++) {
        TISInputSourceRef source = (TISInputSourceRef)CFArrayGetValueAtIndex(sources, i);
        if (!all && !isKeyboardLayout(source))
            continue;

        char id[1024];
        CFStringRef rawID = (CFStringRef)TISGetInputSourceProperty(source, kTISPropertyInputSourceID);
        if (!cstr(rawID, id, sizeof id)) {
            CFRelease(sources);
            if (installedIDs)
                CFRelease(installedIDs);
            fprintf(stderr, "input source id does not fit\n");
            return 1;
        }
        if (id[0] == '\0')
            continue;
        if (all) {
            int on = rawID && installedIDs && CFSetContainsValue(installedIDs, rawID);
            printf("%c%c %s\n", strcmp(id, currentID) == 0 ? '*' : ' ', on ? '+' : ' ', id);
            printed = 1;
        } else if (list)
            printf("%c %s\n", strcmp(id, currentID) == 0 ? '*' : ' ', id);
        else if (strcmp(id, currentID) == 0) {
            printf("%s\n", id);
            printed = 1;
        }
    }

    CFRelease(sources);
    if (installedIDs)
        CFRelease(installedIDs);
    if (all)
        return printed ? 0 : 1;
    return list || printed ? 0 : 1;
}
