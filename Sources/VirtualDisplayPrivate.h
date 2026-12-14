// Private CoreGraphics virtual-display API, re-declared for compilation.
// Apple ships no public header; these interfaces are read from the runtime
// (CGVirtualDisplayDescriptor / CGVirtualDisplay / CGVirtualDisplayMode /
// CGVirtualDisplaySettings, macOS 11+).
#import <Foundation/Foundation.h>
#import <CoreGraphics/CoreGraphics.h>
#import <dispatch/dispatch.h>

NS_ASSUME_NONNULL_BEGIN

@interface CGVirtualDisplayDescriptor : NSObject
@property (nonatomic, strong) dispatch_queue_t queue;
@property (nonatomic, copy) NSString *name;
@property (nonatomic) CGPoint whitePoint;
@property (nonatomic) CGPoint redPrimary;
@property (nonatomic) CGPoint greenPrimary;
@property (nonatomic) CGPoint bluePrimary;
@property (nonatomic) unsigned int maxPixelsWide;
@property (nonatomic) unsigned int maxPixelsHigh;
@property (nonatomic) CGSize sizeInMillimeters;
@property (nonatomic) unsigned int serialNum;
@property (nonatomic) unsigned int productID;
@property (nonatomic) unsigned int vendorID;
@end

@interface CGVirtualDisplay : NSObject
@property (nonatomic, readonly) unsigned int displayID;
- (instancetype)initWithDescriptor:(CGVirtualDisplayDescriptor *)descriptor;
- (BOOL)applySettings:(id)settings;
@end

@interface CGVirtualDisplayMode : NSObject
@property (nonatomic, readonly) unsigned int width;
@property (nonatomic, readonly) unsigned int height;
@property (nonatomic, readonly) double refreshRate;
- (instancetype)initWithWidth:(unsigned int)width height:(unsigned int)height refreshRate:(double)refreshRate;
@end

@interface CGVirtualDisplaySettings : NSObject
@property (nonatomic) unsigned int hiDPI;
@property (nonatomic, copy) NSArray *modes;
@end

@interface RDVirtualDisplay : NSObject
@property (nonatomic, readonly) CGDirectDisplayID displayID;
@property (nonatomic, readonly) NSArray<NSValue *> *logicalModes;
+ (unsigned int)maxPixelWidth;
+ (unsigned int)maxPixelHeight;
+ (unsigned int)maxLogicalWidth;
+ (unsigned int)maxLogicalHeight;
- (BOOL)createWithLogicalModes:(NSArray<NSValue *> *)modes refreshRate:(double)refreshRate;
- (BOOL)updateWithLogicalModes:(NSArray<NSValue *> *)modes refreshRate:(double)refreshRate;
- (void)destroy;
- (BOOL)selectLogicalSize:(CGSize)size;
- (CGSize)currentLogicalSize;
- (BOOL)isMainDisplay;
- (BOOL)setAsMainDisplay;
- (void)restoreOtherDisplaysToOrigin;
- (BOOL)isOnline;
- (BOOL)hasHiDPIModeForLogicalSize:(CGSize)size;
@end

NS_ASSUME_NONNULL_END