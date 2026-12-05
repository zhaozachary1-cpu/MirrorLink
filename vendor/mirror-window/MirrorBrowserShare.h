// Copyright MirrorLink contributors. SPDX-License-Identifier: Apache-2.0
#import <Foundation/Foundation.h>
struct AVFrame;
typedef NS_ENUM(NSInteger, MLShareStatus) { MLShareReady, MLShareUnavailable, MLShareExpired };

// All server state and access to the live screen are confined to the SDL/Cocoa
// main thread. Only a retained video frame goes to the JPEG encoding queue.
@interface MLBrowserShare : NSObject
@property(nonatomic, readonly) NSURL *URL;
- (instancetype)initWithPage:(NSData *)page frame:(const struct AVFrame *(^)(unsigned *orientation))frame;
- (void)startWithChange:(void (^)(MLShareStatus))change;
- (void)stop;
@end
