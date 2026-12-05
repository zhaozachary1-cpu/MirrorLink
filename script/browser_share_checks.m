// Copyright MirrorLink contributors. SPDX-License-Identifier: Apache-2.0
// Real HTTP and JPEG encoding, with a synthetic frame and a loopback-only LAN.
#import "../vendor/mirror-window/MirrorBrowserShare.m"
#import <ImageIO/ImageIO.h>

@interface MLTestShare : MLBrowserShare
@end
@implementation MLTestShare
- (NSArray *)addresses {
    MLShareAddress *a = [MLShareAddress new];
    a.family = AF_INET; a.host = @"127.0.0.1";
    uint8_t ip[] = {127, 0, 0, 1}, mask[] = {255, 0, 0, 0};
    a.ip = [NSData dataWithBytes:ip length:4]; a.mask = [NSData dataWithBytes:mask length:4];
    return @[a];
}
@end

static void check(BOOL ok, NSString *label) {
    if (!ok) { fprintf(stderr, "FAIL: %s\n", label.UTF8String); exit(1); }
    printf("PASS: %s\n", label.UTF8String);
}
static void waitFor(BOOL (^done)(void)) {
    NSDate *until = [NSDate dateWithTimeIntervalSinceNow:5];
    while (!done() && until.timeIntervalSinceNow > 0)
        [NSRunLoop.mainRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:.01]];
    if (!done()) { fprintf(stderr, "FAIL: share request timed out\n"); exit(1); }
}
static NSData *request(NSURLSession *session, NSURL *url, NSString *method, NSInteger expected, NSString **revision) {
    NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:url];
    req.HTTPMethod = method;
    __block BOOL done = NO;
    __block NSData *result; __block NSHTTPURLResponse *http;
    [[session dataTaskWithRequest:req completionHandler:^(NSData *bytes, NSURLResponse *response, NSError *err) {
        dispatch_async(dispatch_get_main_queue(), ^{ result = bytes; http = (NSHTTPURLResponse *)response; done = YES; });
    }] resume];
    waitFor(^BOOL{ return done; });
    check(http.statusCode == expected, [NSString stringWithFormat:@"%@ returned %ld", method, (long)expected]);
    if (revision) *revision = [http valueForHTTPHeaderField:@"X-Mirror-Frame"];
    return result;
}
static BOOL dimensions(NSData *jpeg, int w, int h) {
    if (!jpeg.length) return NO;
    CGImageSourceRef source = CGImageSourceCreateWithData((__bridge CFDataRef)jpeg, NULL);
    if (!source) return NO;
    NSDictionary *p = CFBridgingRelease(CGImageSourceCopyPropertiesAtIndex(source, 0, NULL));
    CFRelease(source);
    return [p[(id)kCGImagePropertyPixelWidth] intValue] == w && [p[(id)kCGImagePropertyPixelHeight] intValue] == h;
}

int main(void) { @autoreleasepool {
    AVFrame *frame = av_frame_alloc(); frame->format = AV_PIX_FMT_YUV420P;
    frame->width = 96; frame->height = 160; frame->pts = 100;
    check(av_frame_get_buffer(frame, 32) == 0, @"allocated synthetic video frame");
    for (int i = 0; i < 3; i++) memset(frame->data[i], 128, frame->linesize[i] * (i ? 80 : 160));
    __block unsigned rotation = 0;
    MLTestShare *(^make)(void) = ^MLTestShare *{
        return [[MLTestShare alloc] initWithPage:[@"viewer" dataUsingEncoding:NSUTF8StringEncoding]
            frame:^const AVFrame *(unsigned *o) { *o = rotation; return frame; }];
    };
    MLTestShare *a = make(), *b = make();
    check(!a.URL && !b.URL, @"listeners are initially off");
    check(![a.addresses.firstObject containsHost:"192.168.1.1"], @"off-subnet connections are excluded");
    __block BOOL expired = NO;
    [a startWithChange:^(MLShareStatus status) { expired |= status == MLShareExpired; }];
    [b startWithChange:^(MLShareStatus status) {}];
    waitFor(^BOOL{ return a.URL && b.URL; });
    NSURL *firstURL = a.URL;
    check(![a.URL.path isEqual:b.URL.path], @"each simultaneously active phone gets a separate link");
    NSURLSessionConfiguration *config = [NSURLSessionConfiguration ephemeralSessionConfiguration];
    config.connectionProxyDictionary = @{}; config.timeoutIntervalForRequest = 3;
    NSURLSession *session = [NSURLSession sessionWithConfiguration:config];
    check([request(session, firstURL, @"GET", 200, nil) isEqual:a.page], @"viewer page served");
    request(session, [NSURL URLWithString:firstURL.path relativeToURL:b.URL], @"GET", 404, nil);
    request(session, firstURL, @"POST", 404, nil);
    NSURL *frames = [NSURL URLWithString:@"frame?v=" relativeToURL:firstURL];
    NSString *revision = nil;
    check(dimensions(request(session, frames, @"GET", 200, &revision), 96, 160), @"first viewer gets existing static phone frame");
    request(session, [NSURL URLWithString:[@"frame?v=" stringByAppendingString:revision] relativeToURL:firstURL], @"GET", 204, nil);
    rotation = 1; a.lastSample = 0;
    check(dimensions(request(session, frames, @"GET", 200, nil), 160, 96), @"rotated picture invalidates cached JPEG");
    a.expires = [NSDate distantPast];
    request(session, firstURL, @"GET", 0, nil);
    check(expired && !a.URL && !a.listener && !a.jpeg && !a.peers.count, @"expiry clears frames, sockets and address");
    request(session, b.URL, @"GET", 200, nil);
    [b stop];
    check(!b.URL && !b.listener, @"manual stop releases the other phone independently");
    [session invalidateAndCancel];
    AVFrame *owned = frame; av_frame_free(&owned);
    return 0;
}}
