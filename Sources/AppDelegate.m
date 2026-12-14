#import "AppDelegate.h"
#import "VirtualDisplayPrivate.h"
#import "LoginLaunch.h"

static NSString *const kDefaultModes[] = {
  @"800x600", @"1280x800", @"1680x1050", @"1920x1200", @"1920x1080",
  @"2560x1080", @"3440x1440", @"3840x1080", @"1200x1920", @"3840x2160",
  @"3840x2400", @"2160x3840"
};

static NSString *const kPresetModes[] = {
  @"800x600", @"1024x768", @"1280x800", @"1680x1050", @"1920x1200",
  @"1280x720", @"1920x1080", @"2560x1440", @"2560x1080", @"3440x1440",
  @"3840x1080", @"3840x1600", @"3840x2160", @"3840x2400", @"2160x3840",
  @"2880x2880", @"1200x1920", @"1600x1600"
};

// Defaults for the validation window exposed in config.json.
static const double kDefaultMinShortSide = 600.0;
static const double kDefaultMinLongSide = 800.0;
static const double kDefaultMinAspect = 0.5;   // 1:2 portrait
static const double kDefaultMaxAspect = 3.6;   // just above 32:9
static const unsigned int kDefaultMaxLogicalWidth = 3840;
static const unsigned int kDefaultMaxLogicalHeight = 3840;
static const double kDefaultMaxPixelCount = 3840.0 * 2400.0; // 4K-class pixel budget

static CGSize RDSizeFromString(NSString *string) {
  if (![string isKindOfClass:[NSString class]]) return CGSizeZero;
  NSString *normalized = [[string lowercaseString] stringByReplacingOccurrencesOfString:@"×" withString:@"x"];
  normalized = [normalized stringByReplacingOccurrencesOfString:@" " withString:@""];
  NSArray<NSString *> *parts = [normalized componentsSeparatedByString:@"x"];
  if (parts.count != 2) return CGSizeZero;
  int width = parts[0].intValue;
  int height = parts[1].intValue;
  if (width < 1 || height < 1) return CGSizeZero;
  return CGSizeMake(width, height);
}

static NSString *RDStringFromSize(CGSize size) {
  return [NSString stringWithFormat:@"%.0fx%.0f", size.width, size.height];
}

static int RDGreatestCommonDivisor(int a, int b) {
  a = abs(a); b = abs(b);
  while (b != 0) { int t = a % b; a = b; b = t; }
  return a;
}

static NSString *RDAspectLabel(CGSize size) {
  int width = (int)lround(size.width);
  int height = (int)lround(size.height);
  if (width <= 0 || height <= 0) return @"";
  int gcd = RDGreatestCommonDivisor(width, height);
  int rw = width / gcd;
  int rh = height / gcd;
  if (rw <= 40 && rh <= 40) return [NSString stringWithFormat:@" (%d:%d)", rw, rh];
  return [NSString stringWithFormat:@" (%.2f:1)", (double)width / (double)height];
}

static BOOL RDArrayContainsSize(NSArray<NSValue *> *modes, CGSize size) {
  for (NSValue *value in modes) {
    if (CGSizeEqualToSize([value sizeValue], size)) return YES;
  }
  return NO;
}

static double RDDoubleFromConfig(id value, double fallback) {
  if ([value isKindOfClass:[NSNumber class]]) return [value doubleValue];
  if ([value isKindOfClass:[NSString class]]) return [value doubleValue];
  return fallback;
}

static unsigned int RDUIntFromConfig(id value, unsigned int fallback) {
  if ([value isKindOfClass:[NSNumber class]]) return [value unsignedIntValue];
  if ([value isKindOfClass:[NSString class]]) return [value intValue];
  return fallback;
}

static BOOL RDBoolFromConfig(id value, BOOL fallback) {
  if ([value isKindOfClass:[NSNumber class]]) return [value boolValue];
  if ([value isKindOfClass:[NSString class]]) return [value boolValue];
  return fallback;
}

typedef NS_ENUM(NSInteger, RDInterfaceLanguage) {
  RDInterfaceLanguageEnglish = 0,
  RDInterfaceLanguageSimplifiedChinese = 1,
};

static RDInterfaceLanguage RDLanguageFromConfig(id value) {
  if ([value isKindOfClass:[NSString class]] &&
      [[value lowercaseString] hasPrefix:@"zh"]) {
    return RDInterfaceLanguageSimplifiedChinese;
  }
  return RDInterfaceLanguageEnglish;
}

static NSString *RDLanguageCode(RDInterfaceLanguage language) {
  return language == RDInterfaceLanguageSimplifiedChinese ? @"zh-Hans" : @"en";
}

#define RDText(en, zh) ((_language == RDInterfaceLanguageSimplifiedChinese) ? (zh) : (en))

@interface RDAppDelegate ()
- (NSString *)configurationDirectory;
- (void)loadConfiguration;
- (void)saveConfiguration;
- (BOOL)validateLogicalSize:(CGSize)size message:(NSString **)message;
- (BOOL)modeListContainsSize:(CGSize)size;
- (BOOL)createVirtualDisplay;
- (BOOL)applyDisplayMode:(CGSize)size;
- (void)recreateVirtualDisplay;
- (void)workspaceDidWake:(NSNotification *)notification;
- (void)setupStatusItem;
- (void)ensureLaunchAgent;
- (void)updateStatusItemTitle;
- (void)handleURL:(NSURL *)url;
- (void)showMessage:(NSString *)message;
- (void)menuSelectMode:(NSMenuItem *)item;
- (void)menuAddPreset:(NSMenuItem *)item;
- (void)menuCustomResolution:(id)sender;
- (void)menuDeleteCurrentMode:(id)sender;
- (void)menuSetMain:(id)sender;
- (void)menuToggleAutoMain:(NSMenuItem *)item;
- (void)menuToggleShowResolution:(NSMenuItem *)item;
- (void)menuSelectLanguage:(NSMenuItem *)item;
- (void)menuRecreate:(id)sender;
- (void)menuOpenConfigFolder:(id)sender;
- (void)menuUninstall:(id)sender;
- (void)menuQuit:(id)sender;
@end

@implementation RDAppDelegate {
  NSStatusItem *_statusItem;
  RDVirtualDisplay *_virtualDisplay;
  NSArray<NSValue *> *_modes;
  NSString *_selectedMode;
  BOOL _autoMain;
  BOOL _showResolution;
  RDInterfaceLanguage _language;
  NSString *_configPath;
  BOOL _recreating;
  double _minShortSide;
  double _minLongSide;
  double _minAspect;
  double _maxAspect;
  unsigned int _maxLogicalWidth;
  unsigned int _maxLogicalHeight;
  double _maxPixelCount;
}

- (void)applicationWillFinishLaunching:(NSNotification *)notification {
  // Configuration must exist before a launch-URL (aspectra://...) is handled.
  if (_modes.count == 0) [self loadConfiguration];
}

- (void)applicationDidFinishLaunching:(NSNotification *)notification {
  if (_modes.count == 0) [self loadConfiguration];
  [self setupStatusItem];
  [self ensureLaunchAgent];
  [self createVirtualDisplay];
  [[[NSWorkspace sharedWorkspace] notificationCenter] addObserver:self
                                                          selector:@selector(workspaceDidWake:)
                                                              name:NSWorkspaceDidWakeNotification
                                                            object:nil];
}

- (BOOL)applicationShouldTerminateAfterLastWindowClosed:(NSApplication *)sender {
  return NO;
}

- (void)applicationWillTerminate:(NSNotification *)notification {
  if (_virtualDisplay) {
    if ([_virtualDisplay isMainDisplay]) [_virtualDisplay restoreOtherDisplaysToOrigin];
    [_virtualDisplay destroy];
    _virtualDisplay = nil;
  }
}

- (void)application:(NSApplication *)application openURLs:(NSArray<NSURL *> *)urls {
  if (_modes.count == 0) [self loadConfiguration];
  for (NSURL *url in urls) [self handleURL:url];
}

#pragma mark - Configuration

- (NSString *)configurationDirectory {
  NSString *base = [NSSearchPathForDirectoriesInDomains(NSApplicationSupportDirectory, NSUserDomainMask, YES) firstObject];
  return [base stringByAppendingPathComponent:@"Aspectra"];
}

- (void)loadConfiguration {
  NSString *directory = [self configurationDirectory];
  [[NSFileManager defaultManager] createDirectoryAtPath:directory withIntermediateDirectories:YES attributes:nil error:nil];
  _configPath = [directory stringByAppendingPathComponent:@"config.json"];

  NSDictionary *dict = nil;
  if ([[NSFileManager defaultManager] fileExistsAtPath:_configPath]) {
    NSData *data = [NSData dataWithContentsOfFile:_configPath];
    if (data) {
      id parsed = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
      if ([parsed isKindOfClass:[NSDictionary class]]) {
        dict = parsed;
      } else if (parsed) {
        NSLog(@"Aspectra: config root is not a dictionary; using defaults");
      }
    }
  }

  // Limits must be loaded BEFORE validating configured modes.
  _minShortSide = RDDoubleFromConfig(dict[@"minShortSide"], kDefaultMinShortSide);
  _minLongSide = RDDoubleFromConfig(dict[@"minLongSide"], kDefaultMinLongSide);
  _minAspect = RDDoubleFromConfig(dict[@"minAspect"], kDefaultMinAspect);
  _maxAspect = RDDoubleFromConfig(dict[@"maxAspect"], kDefaultMaxAspect);
  _maxLogicalWidth = RDUIntFromConfig(dict[@"maxWidth"], kDefaultMaxLogicalWidth);
  _maxLogicalHeight = RDUIntFromConfig(dict[@"maxHeight"], kDefaultMaxLogicalHeight);
  _maxPixelCount = RDDoubleFromConfig(dict[@"maxPixels"], kDefaultMaxPixelCount);
  if (_minShortSide < 1) _minShortSide = kDefaultMinShortSide;
  if (_minLongSide < _minShortSide) _minLongSide = _minShortSide;
  if (_minAspect <= 0 || _minAspect >= 1) _minAspect = kDefaultMinAspect;
  if (_maxAspect <= 1) _maxAspect = kDefaultMaxAspect;
  if (_maxAspect <= _minAspect) _maxAspect = kDefaultMaxAspect;
  _maxLogicalWidth = MIN(_maxLogicalWidth, [RDVirtualDisplay maxLogicalWidth]);
  _maxLogicalHeight = MIN(_maxLogicalHeight, [RDVirtualDisplay maxLogicalHeight]);
  if (_maxLogicalWidth < 1) _maxLogicalWidth = [RDVirtualDisplay maxLogicalWidth];
  if (_maxLogicalHeight < 1) _maxLogicalHeight = [RDVirtualDisplay maxLogicalHeight];
  if (_maxPixelCount < 1) _maxPixelCount = kDefaultMaxPixelCount;
  double maxArea = (double)_maxLogicalWidth * (double)_maxLogicalHeight;
  if (_maxPixelCount > maxArea) _maxPixelCount = maxArea;

  NSArray *modeStrings = [dict[@"modes"] isKindOfClass:[NSArray class]] ? dict[@"modes"] : nil;
  if (modeStrings.count == 0) {
    NSMutableArray *defaults = [NSMutableArray array];
    for (size_t i = 0; i < sizeof(kDefaultModes) / sizeof(kDefaultModes[0]); i++) [defaults addObject:kDefaultModes[i]];
    modeStrings = defaults;
  }

  NSMutableArray<NSValue *> *parsedModes = [NSMutableArray array];
  NSMutableArray<NSString *> *normalizedStrings = [NSMutableArray array];
  BOOL repaired = NO;
  for (NSString *string in modeStrings) {
    CGSize size = RDSizeFromString(string);
    NSString *error = nil;
    if (![self validateLogicalSize:size message:&error]) {
      NSLog(@"Aspectra: ignoring configured mode %@ (%@)", string, error);
      repaired = YES;
      continue;
    }
    if (RDArrayContainsSize(parsedModes, size)) continue;
    [parsedModes addObject:[NSValue valueWithSize:size]];
    [normalizedStrings addObject:RDStringFromSize(size)];
  }

  // Try built-in defaults under the configured limits before giving up.
  if (parsedModes.count == 0) {
    for (size_t i = 0; i < sizeof(kDefaultModes) / sizeof(kDefaultModes[0]); i++) {
      CGSize size = RDSizeFromString(kDefaultModes[i]);
      if (![self validateLogicalSize:size message:NULL]) continue;
      if (RDArrayContainsSize(parsedModes, size)) continue;
      [parsedModes addObject:[NSValue valueWithSize:size]];
      [normalizedStrings addObject:RDStringFromSize(size)];
    }
  }

  // Badly edited limits (e.g. maxWidth too small) must not leave the app with no modes.
  if (parsedModes.count == 0) {
    _minShortSide = kDefaultMinShortSide;
    _minLongSide = kDefaultMinLongSide;
    _minAspect = kDefaultMinAspect;
    _maxAspect = kDefaultMaxAspect;
    _maxLogicalWidth = [RDVirtualDisplay maxLogicalWidth];
    _maxLogicalHeight = [RDVirtualDisplay maxLogicalHeight];
    _maxPixelCount = kDefaultMaxPixelCount;
    for (size_t i = 0; i < sizeof(kDefaultModes) / sizeof(kDefaultModes[0]); i++) {
      CGSize size = RDSizeFromString(kDefaultModes[i]);
      if (RDArrayContainsSize(parsedModes, size)) continue;
      [parsedModes addObject:[NSValue valueWithSize:size]];
      [normalizedStrings addObject:RDStringFromSize(size)];
    }
    repaired = YES;
  }
  _modes = parsedModes;

  NSString *preferred = [dict[@"default"] isKindOfClass:[NSString class]] ? dict[@"default"] : nil;
  NSString *selected = nil;
  if (preferred) {
    CGSize preferredSize = RDSizeFromString(preferred);
    NSString *normalized = RDStringFromSize(preferredSize);
    if (preferredSize.width > 0 && [normalizedStrings containsObject:normalized]) selected = normalized;
  }
  if (!selected) {
    selected = [normalizedStrings containsObject:@"1680x1050"] ? @"1680x1050" : normalizedStrings.firstObject;
  }
  _selectedMode = selected;
  _autoMain = RDBoolFromConfig(dict[@"autoMain"], YES);
  _language = RDLanguageFromConfig(dict[@"language"]);
  _showResolution = RDBoolFromConfig(dict[@"showResolution"], YES);

  if (!dict || repaired) [self saveConfiguration];
}
- (void)saveConfiguration {
  if (!_configPath) return;
  NSMutableArray<NSString *> *modeStrings = [NSMutableArray array];
  for (NSValue *value in _modes) [modeStrings addObject:RDStringFromSize([value sizeValue])];
  NSDictionary *dict = @{
    @"modes": modeStrings,
    @"default": _selectedMode ?: @"",
    @"autoMain": @(_autoMain),
    @"showResolution": @(_showResolution),
    @"language": RDLanguageCode(_language),
    @"minShortSide": @(_minShortSide),
    @"minLongSide": @(_minLongSide),
    @"minAspect": @(_minAspect),
    @"maxAspect": @(_maxAspect),
    @"maxWidth": @(_maxLogicalWidth),
    @"maxHeight": @(_maxLogicalHeight),
    @"maxPixels": @(_maxPixelCount),
  };
  NSData *data = [NSJSONSerialization dataWithJSONObject:dict options:NSJSONWritingPrettyPrinted error:nil];
  [data writeToFile:_configPath atomically:YES];
}

#pragma mark - Validation

- (BOOL)validateLogicalSize:(CGSize)size message:(NSString **)message {
  if (size.width < 1 || size.height < 1) {
    if (message) *message = RDText(@"Invalid resolution. Use width x height, for example 1920x1200.",
                                   @"分辨率无效。请输入“宽 x 高”，例如 1920x1200。");
    return NO;
  }
  double shortSide = MIN(size.width, size.height);
  double longSide = MAX(size.width, size.height);
  if (shortSide < _minShortSide || longSide < _minLongSide) {
    if (message) *message = _language == RDInterfaceLanguageSimplifiedChinese
      ? [NSString stringWithFormat:@"最小支持 %.0f×%.0f（短边至少 %.0f、长边至少 %.0f）。",
         _minLongSide, _minShortSide, _minShortSide, _minLongSide]
      : [NSString stringWithFormat:@"Minimum resolution: %.0f×%.0f (short side ≥ %.0f, long side ≥ %.0f).",
         _minLongSide, _minShortSide, _minShortSide, _minLongSide];
    return NO;
  }
  if (size.width > (double)_maxLogicalWidth || size.height > (double)_maxLogicalHeight) {
    if (message) *message = _language == RDInterfaceLanguageSimplifiedChinese
      ? [NSString stringWithFormat:@"最长边不能超过 %u（4K 级上限）。", MAX(_maxLogicalWidth, _maxLogicalHeight)]
      : [NSString stringWithFormat:@"The longest side must not exceed %u (4K-class limit).", MAX(_maxLogicalWidth, _maxLogicalHeight)];
    return NO;
  }
  double pixelCount = size.width * size.height;
  if (pixelCount > _maxPixelCount) {
    if (message) *message = _language == RDInterfaceLanguageSimplifiedChinese
      ? [NSString stringWithFormat:@"总像素不能超过约 %.0f 万（4K 级上限）。", _maxPixelCount / 10000.0]
      : [NSString stringWithFormat:@"Total pixels must not exceed %.2f MP (4K-class limit).", _maxPixelCount / 1000000.0];
    return NO;
  }
  double aspect = size.width / size.height;
  if (aspect < _minAspect || aspect > _maxAspect) {
    if (message) *message = _language == RDInterfaceLanguageSimplifiedChinese
      ? [NSString stringWithFormat:@"长宽比限制在 1:2 ～ %.1f:1（含 32:9），避免出现细长条。", _maxAspect]
      : [NSString stringWithFormat:@"Aspect ratio must be between 1:2 and %.1f:1 (including 32:9).", _maxAspect];
    return NO;
  }
  return YES;
}

- (BOOL)modeListContainsSize:(CGSize)size {
  return RDArrayContainsSize(_modes, size);
}

#pragma mark - Display lifecycle

- (BOOL)createVirtualDisplay {
  if (_virtualDisplay) return YES;
  if (_modes.count == 0) [self loadConfiguration];
  if (_modes.count == 0) {
    NSLog(@"Aspectra: no configured modes");
    return NO;
  }
  RDVirtualDisplay *display = [RDVirtualDisplay new];
  if (![display createWithLogicalModes:_modes refreshRate:60.0]) {
    NSLog(@"Aspectra: failed to create virtual display");
    [self showMessage:RDText(@"Unable to create the virtual display (private API unavailable or invalid modes).", @"虚拟屏创建失败（私有 API 不可用或模式无效）。")];
    return NO;
  }
  _virtualDisplay = display;
  [self updateStatusItemTitle];

  __weak RDAppDelegate *weakSelf = self;
  dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.8 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
    RDAppDelegate *strongSelf = weakSelf;
    if (!strongSelf || !strongSelf->_virtualDisplay) return;
    CGSize wanted = RDSizeFromString(strongSelf->_selectedMode ?: @"");
    if (wanted.width > 0) [strongSelf applyDisplayMode:wanted];
    if (strongSelf->_autoMain) [strongSelf->_virtualDisplay setAsMainDisplay];
    [strongSelf updateStatusItemTitle];
  });
  return YES;
}

- (BOOL)applyDisplayMode:(CGSize)size {
  NSString *error = nil;
  if (![self validateLogicalSize:size message:&error]) {
    [self showMessage:error];
    return NO;
  }
  BOOL wasNew = ![self modeListContainsSize:size];
  NSArray<NSValue *> *previousModes = _modes;
  if (wasNew) {
    NSMutableArray<NSValue *> *modes = [NSMutableArray arrayWithArray:_modes ?: @[]];
    [modes addObject:[NSValue valueWithSize:size]];
    _modes = [modes copy];
    if (_virtualDisplay && ![_virtualDisplay updateWithLogicalModes:_modes refreshRate:60.0]) {
      _modes = previousModes;
      [self saveConfiguration];
      [self showMessage:RDText(@"Unable to extend the virtual display’s mode list.", @"无法扩展虚拟屏的档位列表。")];
      return NO;
    }
  }
  if (!_virtualDisplay && ![self createVirtualDisplay]) return NO;

  // WindowServer rebuilds the mode list asynchronously after applySettings.
  // Wait until the requested HiDPI mode is actually enumerated before switching.
  NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:5.0];
  while (![_virtualDisplay hasHiDPIModeForLogicalSize:size] && [deadline timeIntervalSinceNow] > 0.0) {
    [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.1]];
  }

  BOOL selected = [_virtualDisplay selectLogicalSize:size];
  if (selected) {
    // A mode change can still be overwritten by the configuration that
    // applySettings just queued, so verify and retry once.
    [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.35]];
    if (!CGSizeEqualToSize([_virtualDisplay currentLogicalSize], size)) {
      selected = [_virtualDisplay selectLogicalSize:size];
    }
  }
  if (!selected) {
    if (wasNew) {
      _modes = previousModes;
      [self saveConfiguration];
      if (_virtualDisplay) [_virtualDisplay updateWithLogicalModes:_modes refreshRate:60.0];
    }
    NSString *error = _language == RDInterfaceLanguageSimplifiedChinese
      ? [NSString stringWithFormat:@"%.0f×%.0f 的 HiDPI 模式不可用。", size.width, size.height]
      : [NSString stringWithFormat:@"The %.0f×%.0f HiDPI mode is unavailable.", size.width, size.height];
    [self showMessage:error];
    return NO;
  }
  _selectedMode = RDStringFromSize(size);
  [self saveConfiguration];
  [self updateStatusItemTitle];
  return YES;
}

- (void)recreateVirtualDisplay {
  if (_recreating) return;
  _recreating = YES;
  if (_virtualDisplay) {
    if ([_virtualDisplay isMainDisplay]) [_virtualDisplay restoreOtherDisplaysToOrigin];
    [_virtualDisplay destroy];
    _virtualDisplay = nil;
  }
  _recreating = NO;
  [self createVirtualDisplay];
  [self updateStatusItemTitle];
}

- (void)workspaceDidWake:(NSNotification *)notification {
  __weak RDAppDelegate *weakSelf = self;
  dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(3.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
    RDAppDelegate *strongSelf = weakSelf;
    if (!strongSelf) return;
    if (!strongSelf->_virtualDisplay || ![strongSelf->_virtualDisplay isOnline]) {
      [strongSelf recreateVirtualDisplay];
    } else {
      CGSize wanted = RDSizeFromString(strongSelf->_selectedMode ?: @"");
      if (wanted.width > 0) [strongSelf applyDisplayMode:wanted];
      if (strongSelf->_autoMain && ![strongSelf->_virtualDisplay isMainDisplay]) {
        [strongSelf->_virtualDisplay setAsMainDisplay];
      }
    }
  });
}

#pragma mark - Status item and menu

- (void)setupStatusItem {
  _statusItem = [[NSStatusBar systemStatusBar] statusItemWithLength:NSVariableStatusItemLength];

  NSImage *menuIcon = [NSImage imageNamed:@"MenuIcon"];
  if (!menuIcon) {
    NSString *path = [[NSBundle mainBundle] pathForResource:@"MenuIcon" ofType:@"png"];
    if (path) menuIcon = [[NSImage alloc] initWithContentsOfFile:path];
  }
  if (menuIcon) {
    menuIcon.template = YES;
    _statusItem.button.image = menuIcon;
    _statusItem.button.imagePosition = NSImageLeft;
    _statusItem.button.imageScaling = NSImageScaleProportionallyDown;
  }

  NSMenu *menu = [[NSMenu alloc] initWithTitle:@"Aspectra"];
  menu.delegate = self;
  _statusItem.menu = menu;
  [self updateStatusItemTitle];
}

- (void)ensureLaunchAgent {
  if (!RDIsInstalledApplication()) {
    NSLog(@"Aspectra: not installed in Applications; login launch unchanged");
    return;
  }
  NSError *error = nil;
  if (!RDEnsureLaunchAgent(&error)) {
    NSLog(@"Aspectra: unable to create LaunchAgent: %@", error);
    [self showMessage:RDText(@"Aspectra could not enable login launch. You can continue using the app, or check the permissions of ~/Library/LaunchAgents.",
                             @"无法启用登录自启。你仍可继续使用 App，也可以检查 ~/Library/LaunchAgents 的权限。")];
    return;
  }
  NSLog(@"Aspectra: LaunchAgent is configured for the installed app");
}

- (void)updateStatusItemTitle {
  if (!_showResolution) {
    _statusItem.button.title = _statusItem.button.image ? @"" : @"Aspectra";
    return;
  }
  CGSize size = _virtualDisplay ? [_virtualDisplay currentLogicalSize] : CGSizeZero;
  if (size.width <= 0) size = RDSizeFromString(_selectedMode ?: @"");
  _statusItem.button.title = (size.width > 0)
    ? [NSString stringWithFormat:@"%.0f×%.0f", size.width, size.height]
    : @"Aspectra";
}

- (void)menuNeedsUpdate:(NSMenu *)menu {
  [menu removeAllItems];

  NSString *header = nil;
  if (_virtualDisplay) {
    CGSize size = [_virtualDisplay currentLogicalSize];
    header = _language == RDInterfaceLanguageSimplifiedChinese
      ? [NSString stringWithFormat:@"当前虚拟屏：%.0f × %.0f%@（HiDPI）", size.width, size.height, RDAspectLabel(size)]
      : [NSString stringWithFormat:@"Virtual display: %.0f × %.0f%@ (HiDPI)", size.width, size.height, RDAspectLabel(size)];
  } else {
    header = RDText(@"Virtual display not created", @"虚拟屏未创建");
  }
  NSMenuItem *headerItem = [[NSMenuItem alloc] initWithTitle:header action:nil keyEquivalent:@""];
  headerItem.enabled = NO;
  [menu addItem:headerItem];
  [menu addItem:[NSMenuItem separatorItem]];

  for (NSValue *value in _modes) {
    CGSize size = [value sizeValue];
    NSString *title = [NSString stringWithFormat:@"%.0f × %.0f%@", size.width, size.height, RDAspectLabel(size)];
    NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:title action:@selector(menuSelectMode:) keyEquivalent:@""];
    item.target = self;
    item.representedObject = value;
    if ([_selectedMode isEqualToString:RDStringFromSize(size)]) item.state = NSControlStateValueOn;
    [menu addItem:item];
  }

  [menu addItem:[NSMenuItem separatorItem]];

  NSMenuItem *customItem = [[NSMenuItem alloc] initWithTitle:RDText(@"Custom Resolution…", @"自定义分辨率…") action:@selector(menuCustomResolution:) keyEquivalent:@""];
  customItem.target = self;
  [menu addItem:customItem];

  NSMenuItem *presetsItem = [[NSMenuItem alloc] initWithTitle:RDText(@"Add Common Resolution", @"添加常用分辨率") action:nil keyEquivalent:@""];
  NSMenu *presetsMenu = [[NSMenu alloc] initWithTitle:RDText(@"Common Resolutions", @"常用分辨率")];
  for (size_t i = 0; i < sizeof(kPresetModes) / sizeof(kPresetModes[0]); i++) {
    CGSize size = RDSizeFromString(kPresetModes[i]);
    NSString *title = [NSString stringWithFormat:@"%.0f × %.0f%@", size.width, size.height, RDAspectLabel(size)];
    NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:title action:@selector(menuAddPreset:) keyEquivalent:@""];
    item.target = self;
    item.representedObject = kPresetModes[i];
    if ([self modeListContainsSize:size]) item.state = NSControlStateValueOn;
    [presetsMenu addItem:item];
  }
  presetsItem.submenu = presetsMenu;
  [menu addItem:presetsItem];

  NSMenuItem *deleteItem = [[NSMenuItem alloc] initWithTitle:RDText(@"Delete Current Mode", @"删除当前档位") action:@selector(menuDeleteCurrentMode:) keyEquivalent:@""];
  deleteItem.target = self;
  deleteItem.enabled = _modes.count > 1;
  [menu addItem:deleteItem];

  [menu addItem:[NSMenuItem separatorItem]];

  NSMenuItem *mainItem = [[NSMenuItem alloc] initWithTitle:RDText(@"Make Virtual Display Main", @"将虚拟屏设为主显示器") action:@selector(menuSetMain:) keyEquivalent:@""];
  mainItem.target = self;
  mainItem.enabled = (_virtualDisplay != nil && ![_virtualDisplay isMainDisplay]);
  [menu addItem:mainItem];

  NSMenuItem *autoItem = [[NSMenuItem alloc] initWithTitle:RDText(@"Make Main Automatically (Login/Wake)", @"自动设为主显示器（登录/唤醒后）") action:@selector(menuToggleAutoMain:) keyEquivalent:@""];
  autoItem.target = self;
  autoItem.state = _autoMain ? NSControlStateValueOn : NSControlStateValueOff;
  [menu addItem:autoItem];

  NSMenuItem *showResolutionItem = [[NSMenuItem alloc] initWithTitle:RDText(@"Show Resolution", @"显示分辨率") action:@selector(menuToggleShowResolution:) keyEquivalent:@""];
  showResolutionItem.target = self;
  showResolutionItem.state = _showResolution ? NSControlStateValueOn : NSControlStateValueOff;
  [menu addItem:showResolutionItem];

  NSMenuItem *languageItem = [[NSMenuItem alloc] initWithTitle:RDText(@"Language", @"语言") action:nil keyEquivalent:@""];
  NSMenu *languageMenu = [[NSMenu alloc] initWithTitle:@"Language"];
  NSMenuItem *englishItem = [[NSMenuItem alloc] initWithTitle:@"English" action:@selector(menuSelectLanguage:) keyEquivalent:@""];
  englishItem.target = self;
  englishItem.representedObject = @"en";
  englishItem.state = _language == RDInterfaceLanguageEnglish ? NSControlStateValueOn : NSControlStateValueOff;
  [languageMenu addItem:englishItem];
  NSMenuItem *chineseItem = [[NSMenuItem alloc] initWithTitle:@"简体中文" action:@selector(menuSelectLanguage:) keyEquivalent:@""];
  chineseItem.target = self;
  chineseItem.representedObject = @"zh-Hans";
  chineseItem.state = _language == RDInterfaceLanguageSimplifiedChinese ? NSControlStateValueOn : NSControlStateValueOff;
  [languageMenu addItem:chineseItem];
  languageItem.submenu = languageMenu;
  [menu addItem:languageItem];

  NSMenuItem *recreateItem = [[NSMenuItem alloc] initWithTitle:RDText(@"Recreate Virtual Display", @"重新创建虚拟屏") action:@selector(menuRecreate:) keyEquivalent:@""];
  recreateItem.target = self;
  [menu addItem:recreateItem];

  NSMenuItem *folderItem = [[NSMenuItem alloc] initWithTitle:RDText(@"Open Configuration Folder", @"打开配置文件目录") action:@selector(menuOpenConfigFolder:) keyEquivalent:@""];
  folderItem.target = self;
  [menu addItem:folderItem];

  NSMenuItem *uninstallItem = [[NSMenuItem alloc] initWithTitle:RDText(@"Uninstall Aspectra…", @"卸载 Aspectra…") action:@selector(menuUninstall:) keyEquivalent:@""];
  uninstallItem.target = self;
  uninstallItem.enabled = RDIsInstalledApplication();
  [menu addItem:uninstallItem];

  [menu addItem:[NSMenuItem separatorItem]];
  NSMenuItem *quitItem = [[NSMenuItem alloc] initWithTitle:[NSString stringWithFormat:@"%@ Aspectra", RDText(@"Quit", @"退出")] action:@selector(menuQuit:) keyEquivalent:@"q"];
  quitItem.target = self;
  [menu addItem:quitItem];
}
- (void)menuSelectMode:(NSMenuItem *)item {
  [self applyDisplayMode:[item.representedObject sizeValue]];
}

- (void)menuAddPreset:(NSMenuItem *)item {
  CGSize size = RDSizeFromString(item.representedObject);
  if (size.width > 0) [self applyDisplayMode:size];
}

- (void)menuCustomResolution:(id)sender {
  NSAlert *alert = [[NSAlert alloc] init];
  alert.messageText = RDText(@"Custom Resolution", @"自定义分辨率");
  if (_language == RDInterfaceLanguageSimplifiedChinese) {
    alert.informativeText = [NSString stringWithFormat:
      @"输入逻辑分辨率，所有档位均按 HiDPI（2x）渲染。范围：短边 ≥ %.0f、长边 ≥ %.0f；最长边 ≤ %u；总像素 ≤ %.0f 万；长宽比 1:2 ～ %.1f:1。",
      _minShortSide, _minLongSide, MAX(_maxLogicalWidth, _maxLogicalHeight),
      _maxPixelCount / 10000.0, _maxAspect];
  } else {
    alert.informativeText = [NSString stringWithFormat:
      @"Enter a logical resolution. All modes use HiDPI (2x). Short side ≥ %.0f, long side ≥ %.0f; longest side ≤ %u; total pixels ≤ %.2f MP; aspect ratio 1:2 to %.1f:1.",
      _minShortSide, _minLongSide, MAX(_maxLogicalWidth, _maxLogicalHeight),
      _maxPixelCount / 1000000.0, _maxAspect];
  }
  [alert addButtonWithTitle:RDText(@"Apply", @"应用")];
  [alert addButtonWithTitle:RDText(@"Cancel", @"取消")];

  NSView *accessory = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 260, 26)];
  NSTextField *widthField = [[NSTextField alloc] initWithFrame:NSMakeRect(0, 0, 90, 24)];
  widthField.stringValue = @"1920";
  widthField.placeholderString = RDText(@"Width", @"宽");
  NSTextField *timesLabel = [[NSTextField alloc] initWithFrame:NSMakeRect(96, 2, 20, 20)];
  timesLabel.stringValue = @"×";
  timesLabel.bezeled = NO;
  timesLabel.editable = NO;
  timesLabel.drawsBackground = NO;
  timesLabel.alignment = NSTextAlignmentCenter;
  NSTextField *heightField = [[NSTextField alloc] initWithFrame:NSMakeRect(120, 0, 90, 24)];
  heightField.stringValue = @"1200";
  heightField.placeholderString = RDText(@"Height", @"高");
  [accessory addSubview:widthField];
  [accessory addSubview:timesLabel];
  [accessory addSubview:heightField];
  alert.accessoryView = accessory;

  [NSApp activateIgnoringOtherApps:YES];
  if ([alert runModal] == NSAlertFirstButtonReturn) {
    CGSize size = CGSizeMake(widthField.intValue, heightField.intValue);
    [self applyDisplayMode:size];
  }
}
- (void)menuDeleteCurrentMode:(id)sender {
  if (_modes.count <= 1) {
    [self showMessage:RDText(@"Keep at least one resolution mode.", @"至少保留一个档位。")];
    return;
  }
  CGSize selected = RDSizeFromString(_selectedMode ?: @"");
  NSMutableArray<NSValue *> *remaining = [NSMutableArray array];
  for (NSValue *value in _modes) {
    if (!CGSizeEqualToSize([value sizeValue], selected)) [remaining addObject:value];
  }
  if (remaining.count == _modes.count) {
    [self showMessage:RDText(@"The current mode is not in the list.", @"当前档位不在列表中。")];
    return;
  }
  _modes = [remaining copy];
  [self saveConfiguration];
  if (_virtualDisplay && ![_virtualDisplay updateWithLogicalModes:_modes refreshRate:60.0]) {
    [self showMessage:RDText(@"Unable to update the mode list.", @"更新档位列表失败。")];
    return;
  }
  CGSize fallback = [remaining.firstObject sizeValue];
  [self applyDisplayMode:fallback];
  [self updateStatusItemTitle];
}

- (void)menuSetMain:(id)sender {
  [_virtualDisplay setAsMainDisplay];
}

- (void)menuToggleAutoMain:(NSMenuItem *)item {
  _autoMain = !_autoMain;
  [self saveConfiguration];
}

- (void)menuToggleShowResolution:(NSMenuItem *)item {
  _showResolution = !_showResolution;
  NSLog(@"Aspectra: showResolution changed to %d", _showResolution);
  [self saveConfiguration];
  [self updateStatusItemTitle];
}

- (void)menuSelectLanguage:(NSMenuItem *)item {
  _language = RDLanguageFromConfig(item.representedObject);
  NSLog(@"Aspectra: language changed to %@", RDLanguageCode(_language));
  [self saveConfiguration];
  [self updateStatusItemTitle];
}

- (void)menuRecreate:(id)sender {
  [self recreateVirtualDisplay];
}

- (void)menuOpenConfigFolder:(id)sender {
  [[NSWorkspace sharedWorkspace] openURL:[NSURL fileURLWithPath:[self configurationDirectory] isDirectory:YES]];
}

- (void)menuUninstall:(id)sender {
  if (!RDIsInstalledApplication()) {
    [self showMessage:RDText(@"Install Aspectra in /Applications or ~/Applications before using uninstall.",
                             @"请先将 Aspectra 安装到 /Applications 或 ~/Applications，再使用卸载功能。")];
    return;
  }

  NSAlert *alert = [[NSAlert alloc] init];
  alert.messageText = RDText(@"Uninstall Aspectra?", @"确定卸载 Aspectra？");
  alert.informativeText = RDText(@"The app will quit, its LaunchAgent will be removed, and the app will be moved to the Trash. Your configuration will be kept.",
                                 @"App 将退出，LaunchAgent 会被移除，App 会移入废纸篓。用户配置将保留。");
  [alert addButtonWithTitle:RDText(@"Uninstall", @"卸载")];
  [alert addButtonWithTitle:RDText(@"Cancel", @"取消")];
  [NSApp activateIgnoringOtherApps:YES];
  if ([alert runModal] != NSAlertFirstButtonReturn) return;

  NSError *error = nil;
  if (!RDRemoveLaunchAgent(&error)) {
    [self showMessage:[NSString stringWithFormat:@"%@ %@",
                       RDText(@"Unable to remove the LaunchAgent:", @"无法移除 LaunchAgent："), error.localizedDescription]];
    return;
  }

  NSURL *bundleURL = [[NSBundle mainBundle] bundleURL];
  [[NSWorkspace sharedWorkspace] recycleURLs:@[bundleURL] completionHandler:^(NSDictionary *newURLs, NSError *error) {
    dispatch_async(dispatch_get_main_queue(), ^{
      if (error) {
        NSError *restoreError = nil;
        BOOL restored = RDEnsureLaunchAgent(&restoreError);
        if (!restored) {
          NSLog(@"Aspectra: unable to restore LaunchAgent after failed Trash operation: %@", restoreError);
          [self showMessage:[NSString stringWithFormat:@"%@ %@ %@",
                             RDText(@"The app could not be moved to the Trash, and the LaunchAgent could not be restored:",
                                    @"App 无法移入废纸篓，LaunchAgent 也无法恢复："), error.localizedDescription, restoreError.localizedDescription]];
        } else {
          [self showMessage:[NSString stringWithFormat:@"%@ %@",
                             RDText(@"The app could not be moved to the Trash. The LaunchAgent was restored:",
                                    @"App 无法移入废纸篓，LaunchAgent 已恢复："), error.localizedDescription]];
        }
        return;
      }
      NSError *bootoutError = nil;
      if (!RDBootoutLaunchAgent(&bootoutError)) {
        [self showMessage:[NSString stringWithFormat:@"%@ %@",
                           RDText(@"The app was moved to the Trash and its plist was removed, but the running service could not be stopped:",
                                  @"App 已移入废纸篓且 plist 已删除，但正在运行的服务无法停止："), bootoutError.localizedDescription]];
        return;
      }
      [NSApp terminate:nil];
    });
  }];
}

- (void)menuQuit:(id)sender {
  [NSApp terminate:nil];
}

#pragma mark - URL scheme

- (void)handleURL:(NSURL *)url {
  if (![url.scheme.lowercaseString isEqualToString:@"aspectra"]) return;
  NSString *host = url.host.lowercaseString;
  NSString *last = url.pathComponents.lastObject;
  if ([host isEqualToString:@"set"]) {
    CGSize size = RDSizeFromString(last);
    if (size.width > 0) [self applyDisplayMode:size];
  } else if ([host isEqualToString:@"main"]) {
    [_virtualDisplay setAsMainDisplay];
  } else if ([host isEqualToString:@"recreate"]) {
    [self recreateVirtualDisplay];
  } else if ([host isEqualToString:@"quit"]) {
    [NSApp terminate:nil];
  }
}

#pragma mark - Alerts

- (void)showMessage:(NSString *)message {
  if (message.length == 0) return;
  NSAlert *alert = [[NSAlert alloc] init];
  alert.messageText = @"Aspectra";
  alert.informativeText = message;
  [alert addButtonWithTitle:RDText(@"OK", @"好")];
  [alert runModal];
}

@end
