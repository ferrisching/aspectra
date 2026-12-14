#import <Foundation/Foundation.h>
#import <CoreGraphics/CoreGraphics.h>

static CFDictionaryRef DuplicateOptions(void) {
  const void *keys[] = { kCGDisplayShowDuplicateLowResolutionModes };
  const void *vals[] = { kCFBooleanTrue };
  return CFDictionaryCreate(kCFAllocatorDefault, keys, vals, 1,
                            &kCFTypeDictionaryKeyCallBacks,
                            &kCFTypeDictionaryValueCallBacks);
}

int main(void) {
  @autoreleasepool {
    uint32_t count = 0;
    CGGetActiveDisplayList(0, NULL, &count);
    CGDirectDisplayID ids[32];
    CGGetActiveDisplayList(32, ids, &count);
    printf("active displays: %u\n", count);
    for (uint32_t i = 0; i < count; i++) {
      CGDirectDisplayID displayID = ids[i];
      CGRect bounds = CGDisplayBounds(displayID);
      CGDisplayModeRef current = CGDisplayCopyDisplayMode(displayID);
      printf("\ndisplay %u  main=%s  origin=(%.0f,%.0f)  logical=%.0fx%.0f\n",
             displayID, CGDisplayIsMain(displayID) ? "yes" : "no",
             bounds.origin.x, bounds.origin.y, bounds.size.width, bounds.size.height);
      if (current) {
        printf("  current: %zux%zu points / %zux%zu pixels @ %.1f Hz\n",
               CGDisplayModeGetWidth(current), CGDisplayModeGetHeight(current),
               CGDisplayModeGetPixelWidth(current), CGDisplayModeGetPixelHeight(current),
               CGDisplayModeGetRefreshRate(current));
        CGDisplayModeRelease(current);
      }
      CFDictionaryRef options = DuplicateOptions();
      CFArrayRef modes = CGDisplayCopyAllDisplayModes(displayID, options);
      CFRelease(options);
      if (modes) {
        printf("  HiDPI modes:");
        int shown = 0;
        for (CFIndex j = 0; j < CFArrayGetCount(modes); j++) {
          CGDisplayModeRef mode = (CGDisplayModeRef)CFArrayGetValueAtIndex(modes, j);
          size_t w = CGDisplayModeGetWidth(mode);
          size_t h = CGDisplayModeGetHeight(mode);
          if (CGDisplayModeGetPixelWidth(mode) == 2 * w && CGDisplayModeGetPixelHeight(mode) == 2 * h) {
            printf("  %zux%zu@%.0f", w, h, CGDisplayModeGetRefreshRate(mode));
            shown++;
          }
        }
        if (shown == 0) printf(" (none)");
        printf("\n");
        CFRelease(modes);
      }
    }
  }
  return 0;
}