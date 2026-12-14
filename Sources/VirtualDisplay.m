#import "VirtualDisplayPrivate.h"
#import <AppKit/AppKit.h>

// HiDPI ceiling: 4K-class logical pixels (long side <= 3840) with a 2x
// backing store. A square 7680 x 7680 pixel ceiling covers 4K UHD
// (3840x2160), 4K 16:10 (3840x2400), 4K portrait (2160x3840) and
// square desktops such as 2880x2880.
static const unsigned int kRDMaxPixelWidth = 7680;
static const unsigned int kRDMaxPixelHeight = 7680;

static CFDictionaryRef RDCreateModeOptions(void) {
  const void *keys[] = { kCGDisplayShowDuplicateLowResolutionModes };
  const void *vals[] = { kCFBooleanTrue };
  return CFDictionaryCreate(kCFAllocatorDefault, keys, vals, 1,
                            &kCFTypeDictionaryKeyCallBacks,
                            &kCFTypeDictionaryValueCallBacks);
}

static NSArray<NSNumber *> *RDActiveDisplayIDs(void) {
  uint32_t count = 0;
  CGGetActiveDisplayList(0, NULL, &count);
  if (count == 0) return @[];
  CGDirectDisplayID *ids = calloc(count, sizeof(CGDirectDisplayID));
  CGGetActiveDisplayList(count, ids, &count);
  NSMutableArray<NSNumber *> *result = [NSMutableArray arrayWithCapacity:count];
  for (uint32_t i = 0; i < count; i++) [result addObject:@(ids[i])];
  free(ids);
  return result;
}

static CGVirtualDisplaySettings *RDMakeSettings(NSArray<NSValue *> *modes, double refreshRate) {
  CGVirtualDisplaySettings *settings = [CGVirtualDisplaySettings new];
  settings.hiDPI = 1;
  NSMutableArray *modeObjects = [NSMutableArray array];
  for (NSValue *value in modes) {
    CGSize size = [value sizeValue];
    long w = lround(size.width);
    long h = lround(size.height);
    if (w < 1 || h < 1) continue;
    if (2 * w > (long)kRDMaxPixelWidth || 2 * h > (long)kRDMaxPixelHeight) continue;
    // Both the 1x and 2x mode must be declared: WindowServer only derives the
    // "looks like WxH with 2Wx2H backing" HiDPI mode when both are present.
    [modeObjects addObject:[[CGVirtualDisplayMode alloc] initWithWidth:(unsigned int)w
                                                               height:(unsigned int)h
                                                          refreshRate:refreshRate]];
    [modeObjects addObject:[[CGVirtualDisplayMode alloc] initWithWidth:(unsigned int)(2 * w)
                                                               height:(unsigned int)(2 * h)
                                                          refreshRate:refreshRate]];
  }
  settings.modes = modeObjects;
  return settings;
}

@implementation RDVirtualDisplay {
  CGVirtualDisplay *_display;
  NSArray<NSValue *> *_logicalModes;
}

+ (unsigned int)maxPixelWidth { return kRDMaxPixelWidth; }
+ (unsigned int)maxPixelHeight { return kRDMaxPixelHeight; }
+ (unsigned int)maxLogicalWidth { return kRDMaxPixelWidth / 2; }
+ (unsigned int)maxLogicalHeight { return kRDMaxPixelHeight / 2; }

- (CGDirectDisplayID)displayID {
  return _display ? (CGDirectDisplayID)_display.displayID : kCGNullDirectDisplay;
}

- (NSArray<NSValue *> *)logicalModes { return _logicalModes ?: @[]; }

- (BOOL)createWithLogicalModes:(NSArray<NSValue *> *)modes refreshRate:(double)refreshRate {
  if (_display) return YES;
  if (modes.count == 0) return NO;
  if (!NSClassFromString(@"CGVirtualDisplay") ||
      !NSClassFromString(@"CGVirtualDisplayDescriptor") ||
      !NSClassFromString(@"CGVirtualDisplayMode") ||
      !NSClassFromString(@"CGVirtualDisplaySettings")) {
    NSLog(@"Aspectra: private CGVirtualDisplay API not available");
    return NO;
  }

  CGVirtualDisplayDescriptor *descriptor = [CGVirtualDisplayDescriptor new];
  descriptor.queue = dispatch_get_main_queue();
  descriptor.name = @"Aspectra";
  descriptor.whitePoint = CGPointMake(0.3127, 0.3290);
  descriptor.redPrimary = CGPointMake(0.640, 0.330);
  descriptor.greenPrimary = CGPointMake(0.300, 0.600);
  descriptor.bluePrimary = CGPointMake(0.150, 0.060);
  descriptor.maxPixelsWide = kRDMaxPixelWidth;
  descriptor.maxPixelsHigh = kRDMaxPixelHeight;
  // Keep the virtual panel physically plausible; too-small reported sizes can
  // keep a virtual display from coming online on recent macOS versions.
  descriptor.sizeInMillimeters = CGSizeMake(600.0, 340.0);
  descriptor.vendorID = 0x4849; // "HI"
  descriptor.serialNum = 0x52454453; // stable identity, keeps arrangements
  descriptor.productID = (uint32_t)((kRDMaxPixelWidth & 0xFFFF) << 16 | (kRDMaxPixelHeight & 0xFFFF));

  CGVirtualDisplay *display = [[CGVirtualDisplay alloc] initWithDescriptor:descriptor];
  if (!display) {
    NSLog(@"Aspectra: CGVirtualDisplay creation failed");
    return NO;
  }

  // Give WindowServer a moment to register the new display before attaching
  // modes; attaching immediately can leave the display out of the online list.
  [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.6]];

  if (![display applySettings:RDMakeSettings(modes, refreshRate)]) {
    NSLog(@"Aspectra: applySettings failed");
    return NO;
  }

  _display = display;
  _logicalModes = [modes copy];
  NSLog(@"Aspectra: virtual display created id=%u (max pixels %ux%u)",
        (unsigned int)display.displayID, kRDMaxPixelWidth, kRDMaxPixelHeight);
  return YES;
}

- (BOOL)updateWithLogicalModes:(NSArray<NSValue *> *)modes refreshRate:(double)refreshRate {
  if (!_display) return [self createWithLogicalModes:modes refreshRate:refreshRate];
  if (modes.count == 0) return NO;
  if (![_display applySettings:RDMakeSettings(modes, refreshRate)]) {
    NSLog(@"Aspectra: updating mode list failed");
    return NO;
  }
  _logicalModes = [modes copy];
  return YES;
}

- (void)destroy {
  if (!_display) return;
  NSLog(@"Aspectra: destroying virtual display id=%u", (unsigned int)_display.displayID);
  _display = nil;
}

- (CGDisplayModeRef)copyHiDPIModeForLogicalSize:(CGSize)size {
  if (!_display) return NULL;
  CGDirectDisplayID displayID = (CGDirectDisplayID)_display.displayID;
  CFDictionaryRef options = RDCreateModeOptions();
  CFArrayRef modeList = CGDisplayCopyAllDisplayModes(displayID, options);
  CFRelease(options);
  if (!modeList) return NULL;
  CGDisplayModeRef result = NULL;
  size_t w = (size_t)lround(size.width);
  size_t h = (size_t)lround(size.height);
  for (CFIndex i = 0; i < CFArrayGetCount(modeList); i++) {
    CGDisplayModeRef mode = (CGDisplayModeRef)CFArrayGetValueAtIndex(modeList, i);
    if (CGDisplayModeGetWidth(mode) == w &&
        CGDisplayModeGetHeight(mode) == h &&
        CGDisplayModeGetPixelWidth(mode) == w * 2 &&
        CGDisplayModeGetPixelHeight(mode) == h * 2) {
      result = (CGDisplayModeRef)CFRetain(mode);
      break;
    }
  }
  CFRelease(modeList);
  return result;
}

- (BOOL)hasHiDPIModeForLogicalSize:(CGSize)size {
  CGDisplayModeRef mode = [self copyHiDPIModeForLogicalSize:size];
  if (mode) { CGDisplayModeRelease(mode); return YES; }
  return NO;
}

- (BOOL)selectLogicalSize:(CGSize)size {
  if (!_display) return NO;
  CGDirectDisplayID displayID = (CGDirectDisplayID)_display.displayID;
  CGDisplayModeRef chosen = [self copyHiDPIModeForLogicalSize:size];
  if (!chosen) {
    NSLog(@"Aspectra: no HiDPI mode for %.0fx%.0f", size.width, size.height);
    return NO;
  }
  CGDisplayConfigRef config = NULL;
  CGError error = CGBeginDisplayConfiguration(&config);
  if (error == kCGErrorSuccess) {
    error = CGConfigureDisplayWithDisplayMode(config, displayID, chosen, NULL);
  }
  if (error == kCGErrorSuccess) {
    error = CGCompleteDisplayConfiguration(config, kCGConfigureForSession);
  } else if (config) {
    CGCancelDisplayConfiguration(config);
  }
  CGDisplayModeRelease(chosen);
  if (error != kCGErrorSuccess) NSLog(@"Aspectra: setting mode failed (%d)", error);
  return error == kCGErrorSuccess;
}

- (CGSize)currentLogicalSize {
  if (!_display) return CGSizeZero;
  return CGDisplayBounds((CGDirectDisplayID)_display.displayID).size;
}

- (BOOL)isMainDisplay {
  if (!_display) return NO;
  return CGDisplayIsMain((CGDirectDisplayID)_display.displayID) ? YES : NO;
}

- (BOOL)isOnline {
  if (!_display) return NO;
  CGDirectDisplayID displayID = (CGDirectDisplayID)_display.displayID;
  if (!CGDisplayIsOnline(displayID)) return NO;
  return [RDActiveDisplayIDs() containsObject:@(displayID)];
}

- (BOOL)setAsMainDisplay {
  if (!_display) return NO;
  CGDirectDisplayID displayID = (CGDirectDisplayID)_display.displayID;
  if (CGDisplayIsMain(displayID)) return YES;
  CGSize size = [self currentLogicalSize];
  if (size.width <= 0) return NO;
  CGDisplayConfigRef config = NULL;
  if (CGBeginDisplayConfiguration(&config) != kCGErrorSuccess) return NO;
  CGError error = CGConfigureDisplayOrigin(config, displayID, 0, 0);
  int x = (int)size.width;
  if (error == kCGErrorSuccess) {
    for (NSNumber *number in RDActiveDisplayIDs()) {
      CGDirectDisplayID other = (CGDirectDisplayID)number.unsignedIntValue;
      if (other == displayID) continue;
      CGSize otherSize = CGDisplayBounds(other).size;
      CGError e = CGConfigureDisplayOrigin(config, other, x, 0);
      if (e == kCGErrorSuccess) x += (int)otherSize.width;
    }
  }
  if (error == kCGErrorSuccess) {
    error = CGCompleteDisplayConfiguration(config, kCGConfigureForSession);
  } else {
    CGCancelDisplayConfiguration(config);
  }
  return error == kCGErrorSuccess;
}

- (void)restoreOtherDisplaysToOrigin {
  if (!_display) return;
  CGDirectDisplayID selfID = (CGDirectDisplayID)_display.displayID;
  NSMutableArray<NSNumber *> *others = [NSMutableArray array];
  for (NSNumber *number in RDActiveDisplayIDs()) {
    if (number.unsignedIntValue != selfID) [others addObject:number];
  }
  if (others.count == 0) return;
  CGDisplayConfigRef config = NULL;
  if (CGBeginDisplayConfiguration(&config) != kCGErrorSuccess) return;
  int x = 0;
  for (NSNumber *number in others) {
    CGDirectDisplayID other = (CGDirectDisplayID)number.unsignedIntValue;
    CGSize size = CGDisplayBounds(other).size;
    CGConfigureDisplayOrigin(config, other, x, 0);
    x += (int)size.width;
  }
  CGCompleteDisplayConfiguration(config, kCGConfigureForSession);
}

@end