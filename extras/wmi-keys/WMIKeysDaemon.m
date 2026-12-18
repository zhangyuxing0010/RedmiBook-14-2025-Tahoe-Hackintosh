// WMIKeysDaemon - polls the WMIKeys kext ring buffer and performs actions.
#import <Foundation/Foundation.h>
#import <IOKit/IOKitLib.h>
#import <dlfcn.h>

typedef Boolean (*MRSendCommandFn)(int, CFDictionaryRef);
static MRSendCommandFn MRSend = NULL;

static void sendMedia(int cmd) {
    if (MRSend) MRSend(cmd, NULL);
}

static io_registry_entry_t findWMID(void) {
    io_iterator_t it = 0;
    io_registry_entry_t found = 0, e;
    if (IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOACPIPlatformDevice"), &it) != KERN_SUCCESS)
        return 0;
    while ((e = IOIteratorNext(it))) {
        CFTypeRef v = IORegistryEntryCreateCFProperty(e, CFSTR("WMIKeysAttached"), kCFAllocatorDefault, 0);
        if (v) { CFRelease(v); found = e; break; }
        IOObjectRelease(e);
    }
    IOObjectRelease(it);
    return found;
}

int main(int argc, char **argv) {
    @autoreleasepool {
        void *mr = dlopen("/System/Library/PrivateFrameworks/MediaRemote.framework/MediaRemote", RTLD_LAZY);
        if (mr) MRSend = (MRSendCommandFn)dlsym(mr, "MRMediaRemoteSendCommand");

        io_registry_entry_t wmid = findWMID();
        if (!wmid) { fprintf(stderr, "WMID not found\n"); return 1; }

        uint32_t last = 0;
        BOOL first = YES;
        for (;;) {
            uint32_t cnt = 0;
            CFTypeRef c = IORegistryEntryCreateCFProperty(wmid, CFSTR("WMIKeysCount"), kCFAllocatorDefault, 0);
            if (c) { cnt = [(__bridge NSNumber *)c unsignedIntValue]; CFRelease(c); }
            if (first) { last = cnt; first = NO; }
            if (cnt != last) {
                CFTypeRef r = IORegistryEntryCreateCFProperty(wmid, CFSTR("WMIKeysRing"), kCFAllocatorDefault, 0);
                if (r) {
                    NSData *d = (__bridge NSData *)r;
                    const uint8_t *b = (const uint8_t *)d.bytes;
                    for (uint32_t i = last; i < cnt; i++) {
                        uint8_t ev = b[i % 32];
                        switch (ev) {
                            case 0x01: sendMedia(5); break;   // F6  -> previous track
                            case 0x23: sendMedia(2); break;   // F7  -> play/pause
                            case 0x03: sendMedia(4); break;   // F8  -> next track
                            case 0x1B: system("open -a /System/Library/CoreServices/Siri.app >/dev/null 2>&1 &"); break;  // F9 -> Siri
                            case 0x25: { char c[512]; snprintf(c, sizeof c, "/usr/bin/osascript \"%s/Library/Application Support/WMIKeys/clickCC.scpt\" >/dev/null 2>&1 &", getenv("HOME")); system(c); } break; // CC
                            default: break;
                        }
                    }
                    CFRelease(r);
                }
                last = cnt;
            }
            usleep(120000);
        }
    }
}
