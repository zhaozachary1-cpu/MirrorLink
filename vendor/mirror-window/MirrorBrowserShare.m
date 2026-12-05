// Copyright MirrorLink contributors. SPDX-License-Identifier: Apache-2.0
#import "MirrorBrowserShare.h"
#import "MirrorShareFrame.h"
#import <Network/Network.h>
#import <SystemConfiguration/SystemConfiguration.h>
#include <arpa/inet.h>
#include <ifaddrs.h>
#include <net/if.h>

@interface MLShareAddress : NSObject
@property NSString *host;
@property NSData *ip, *mask;
@property int family;
- (BOOL)containsHost:(const char *)host;
@end
@implementation MLShareAddress
- (BOOL)containsHost:(const char *)host {
    uint8_t peer[16];
    if (!host || inet_pton(self.family, host, peer) != 1) return NO;
    const uint8_t *local = self.ip.bytes, *mask = self.mask.bytes;
    for (NSUInteger i = 0; i < self.ip.length; i++) if ((peer[i] & mask[i]) != (local[i] & mask[i])) return NO;
    return YES;
}
@end

static NSArray<MLShareAddress *> *lanAddresses(void) {
    struct ifaddrs *interfaces = NULL;
    if (getifaddrs(&interfaces)) return @[];
    NSDictionary *route = CFBridgingRelease(SCDynamicStoreCopyValue(NULL, CFSTR("State:/Network/Global/IPv4")));
    NSMutableArray *choices[4] = {[NSMutableArray new], [NSMutableArray new], [NSMutableArray new], [NSMutableArray new]};
    for (struct ifaddrs *i = interfaces; i; i = i->ifa_next) {
        if (!i->ifa_addr || !i->ifa_netmask || !(i->ifa_flags & IFF_UP) || !(i->ifa_flags & IFF_RUNNING) ||
            i->ifa_flags & (IFF_LOOPBACK | IFF_POINTOPOINT)) continue;
        NSString *name = @(i->ifa_name);
        if (![name hasPrefix:@"en"] && ![name hasPrefix:@"bridge"]) continue;
        int family = i->ifa_addr->sa_family;
        const void *ip, *mask;
        size_t size;
        if (family == AF_INET) {
            ip = &((struct sockaddr_in *)i->ifa_addr)->sin_addr;
            mask = &((struct sockaddr_in *)i->ifa_netmask)->sin_addr;
            size = sizeof(struct in_addr);
        } else if (family == AF_INET6) {
            struct in6_addr *ipv6 = &((struct sockaddr_in6 *)i->ifa_addr)->sin6_addr;
            if (IN6_IS_ADDR_LINKLOCAL(ipv6) || IN6_IS_ADDR_MULTICAST(ipv6)) continue;
            ip = ipv6; mask = &((struct sockaddr_in6 *)i->ifa_netmask)->sin6_addr;
            size = sizeof(struct in6_addr);
        } else continue;
        uint8_t zero[16] = {};
        char text[INET6_ADDRSTRLEN];
        if (!memcmp(mask, zero, size) || !inet_ntop(family, ip, text, sizeof(text))) continue;
        MLShareAddress *address = [MLShareAddress new];
        address.host = @(text); address.family = family;
        address.ip = [NSData dataWithBytes:ip length:size]; address.mask = [NSData dataWithBytes:mask length:size];
        int rank = (family == AF_INET ? 0 : 2) + ([name isEqual:route[@"PrimaryInterface"]] ? 0 : 1);
        [choices[rank] addObject:address];
    }
    freeifaddrs(interfaces);
    NSMutableArray *result = [NSMutableArray new];
    for (int i = 0; i < 4; i++) [result addObjectsFromArray:choices[i]];
    return result;
}

@interface MLSharePeer : NSObject
@property nw_connection_t connection;
@property NSMutableData *headers;
@property NSString *previousFrame;
@end
@implementation MLSharePeer
@end

@interface MLBrowserShare ()
@property nw_listener_t listener;
@property MLShareAddress *address;
@property NSURL *URL;
@property NSData *page, *jpeg;
@property NSString *route;
@property(copy) const AVFrame *(^frame)(unsigned *);
@property(copy) void (^change)(MLShareStatus);
@property NSDate *expires;
@property dispatch_source_t timer;
@property NSMutableSet<MLSharePeer *> *peers, *waiting;
@property dispatch_queue_t worker;
@property CIContext *context;
@property BOOL encoding;
@property uint64_t revision;
@property int64_t lastPTS;
@property unsigned lastOrientation;
@property NSTimeInterval lastSample;
@end

@implementation MLBrowserShare
- (instancetype)initWithPage:(NSData *)page frame:(const AVFrame *(^)(unsigned *))frame {
    if ((self = [super init])) {
        _page = page; _frame = [frame copy];
        _peers = [NSMutableSet new]; _waiting = [NSMutableSet new];
        _worker = dispatch_queue_create("com.mirrorlink.browser.jpeg", DISPATCH_QUEUE_SERIAL);
    }
    return self;
}
- (NSArray<MLShareAddress *> *)addresses { return lanAddresses(); }
- (void)startWithChange:(void (^)(MLShareStatus))change {
    self.change = change;
    self.address = self.addresses.firstObject;
    if (!self.address || !self.page.length) { [self finish:MLShareUnavailable]; return; }
    self.route = [NSString stringWithFormat:@"/%@/", NSUUID.UUID.UUIDString.lowercaseString];
    self.expires = [NSDate dateWithTimeIntervalSinceNow:3600];
    nw_parameters_t params = nw_parameters_create_secure_tcp(NW_PARAMETERS_DISABLE_PROTOCOL, NW_PARAMETERS_DEFAULT_CONFIGURATION);
    nw_parameters_set_local_endpoint(params, nw_endpoint_create_host(self.address.host.UTF8String, "0"));
    self.listener = nw_listener_create(params);
    if (!self.listener) { [self finish:MLShareUnavailable]; return; }
    nw_listener_set_queue(self.listener, dispatch_get_main_queue());
    __weak MLBrowserShare *weakSelf = self;
    nw_listener_set_state_changed_handler(self.listener, ^(nw_listener_state_t state, nw_error_t error) {
        MLBrowserShare *owner = weakSelf;
        if (!owner.listener) return;
        if (state == nw_listener_state_ready) {
            NSString *host = owner.address.family == AF_INET6 ? [NSString stringWithFormat:@"[%@]", owner.address.host] : owner.address.host;
            owner.URL = [NSURL URLWithString:[NSString stringWithFormat:@"http://%@:%u%@", host, nw_listener_get_port(owner.listener), owner.route]];
            if (owner.change) owner.change(MLShareReady);
        } else if (state == nw_listener_state_failed || (state == nw_listener_state_waiting && owner.URL)) {
            [owner finish:MLShareUnavailable];
        }
    });
    nw_listener_set_new_connection_handler(self.listener, ^(nw_connection_t connection) {
        MLBrowserShare *owner = weakSelf;
        if (!owner.listener) { nw_connection_cancel(connection); return; }
        [owner accept:connection];
    });
    self.timer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, dispatch_get_main_queue());
    dispatch_source_set_timer(self.timer, dispatch_time(DISPATCH_TIME_NOW, 5 * NSEC_PER_SEC), 5 * NSEC_PER_SEC, NSEC_PER_SEC / 4);
    dispatch_source_set_event_handler(self.timer, ^{
        MLBrowserShare *owner = weakSelf;
        if (!owner.listener) return;
        if (owner.expires.timeIntervalSinceNow <= 0) { [owner finish:MLShareExpired]; return; }
        for (MLShareAddress *address in owner.addresses)
            if ([address.host isEqual:owner.address.host] && [address.mask isEqual:owner.address.mask]) return;
        [owner finish:MLShareUnavailable];
    });
    dispatch_resume(self.timer);
    nw_listener_start(self.listener);
    // A first-use Local Network prompt may keep the listener waiting.
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 30 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        MLBrowserShare *owner = weakSelf;
        if (owner.listener && !owner.URL) [owner finish:MLShareUnavailable];
    });
}
- (void)finish:(MLShareStatus)status {
    void (^change)(MLShareStatus) = self.change;
    [self stop];
    if (change) change(status);
}
- (void)stop {
    self.change = nil; self.frame = nil; self.URL = nil; self.route = nil; self.jpeg = nil;
    if (self.timer) { dispatch_source_cancel(self.timer); self.timer = nil; }
    if (self.listener) { nw_listener_cancel(self.listener); self.listener = nil; }
    for (MLSharePeer *peer in self.peers) nw_connection_cancel(peer.connection);
    [self.peers removeAllObjects]; [self.waiting removeAllObjects];
}
- (void)closePeer:(MLSharePeer *)peer {
    if (!peer || ![self.peers containsObject:peer]) return;
    [self.peers removeObject:peer]; [self.waiting removeObject:peer];
    nw_connection_cancel(peer.connection);
}
- (void)accept:(nw_connection_t)connection {
    nw_endpoint_t endpoint = nw_connection_copy_endpoint(connection);
    if (self.peers.count >= 32 || ![self.address containsHost:nw_endpoint_get_hostname(endpoint)]) {
        nw_connection_cancel(connection); return;
    }
    MLSharePeer *peer = [MLSharePeer new];
    peer.connection = connection; peer.headers = [NSMutableData new];
    [self.peers addObject:peer];
    nw_connection_set_queue(connection, dispatch_get_main_queue());
    __weak MLBrowserShare *weakSelf = self;
    __weak MLSharePeer *weakPeer = peer;
    nw_connection_set_state_changed_handler(connection, ^(nw_connection_state_t state, nw_error_t error) {
        if (state == nw_connection_state_failed || state == nw_connection_state_cancelled) [weakSelf closePeer:weakPeer];
    });
    nw_connection_start(connection);
    [self receive:peer];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 6 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{ [weakSelf closePeer:weakPeer]; });
}
- (void)receive:(MLSharePeer *)peer {
    __weak MLBrowserShare *weakSelf = self;
    nw_connection_receive(peer.connection, 1, (uint32_t)(8192 - peer.headers.length),
        ^(dispatch_data_t bytes, nw_content_context_t context, bool finished, nw_error_t error) {
        MLBrowserShare *owner = weakSelf;
        if (![owner.peers containsObject:peer]) return;
        if (bytes) [peer.headers appendData:(NSData *)bytes];
        NSData *terminator = [NSData dataWithBytes:"\r\n\r\n" length:4];
        if ([peer.headers rangeOfData:terminator options:0 range:NSMakeRange(0, peer.headers.length)].location != NSNotFound) {
            [owner handle:peer];
        } else if (error || finished || peer.headers.length >= 8192) [owner closePeer:peer];
        else [owner receive:peer];
    });
}
- (void)respond:(MLSharePeer *)peer status:(NSString *)status type:(NSString *)type body:(NSData *)body frameID:(NSString *)frameID {
    if (![self.peers containsObject:peer]) return;
    NSString *head = [NSString stringWithFormat:@"HTTP/1.1 %@\r\nContent-Type: %@\r\nContent-Length: %lu\r\n"
        "Cache-Control: no-store\r\nReferrer-Policy: no-referrer\r\nX-Content-Type-Options: nosniff\r\nX-Frame-Options: DENY\r\n"
        "Content-Security-Policy: default-src 'none'; script-src 'unsafe-inline'; style-src 'unsafe-inline'; img-src blob:; connect-src 'self'; frame-ancestors 'none'; base-uri 'none'\r\n"
        "%@Connection: close\r\n\r\n", status, type, (unsigned long)body.length,
        frameID ? [NSString stringWithFormat:@"X-Mirror-Frame: %@\r\n", frameID] : @""];
    NSMutableData *packet = [[head dataUsingEncoding:NSUTF8StringEncoding] mutableCopy];
    if (body) [packet appendData:body];
    dispatch_data_t data = dispatch_data_create(packet.bytes, packet.length, dispatch_get_main_queue(), ^{ (void)packet; });
    __weak MLBrowserShare *weakSelf = self;
    nw_connection_send(peer.connection, data, NW_CONNECTION_FINAL_MESSAGE_CONTEXT, true, ^(nw_error_t error) { [weakSelf closePeer:peer]; });
}
- (void)handle:(MLSharePeer *)peer {
    if (self.expires.timeIntervalSinceNow <= 0) { [self finish:MLShareExpired]; return; }
    NSString *request = [[NSString alloc] initWithData:peer.headers encoding:NSISOLatin1StringEncoding];
    peer.headers = nil;
    NSArray *fields = [[[request componentsSeparatedByString:@"\r\n"] firstObject] componentsSeparatedByString:@" "];
    if (fields.count == 3 && [fields[0] isEqual:@"GET"] && [fields[2] hasPrefix:@"HTTP/1."]) {
        if ([fields[1] isEqual:self.route]) {
            [self respond:peer status:@"200 OK" type:@"text/html; charset=utf-8" body:self.page frameID:nil]; return;
        }
        NSString *prefix = [self.route stringByAppendingString:@"frame?v="];
        if ([fields[1] hasPrefix:prefix]) {
            NSString *previous = [fields[1] substringFromIndex:prefix.length];
            if (previous.length <= 20 && [previous rangeOfCharacterFromSet:NSCharacterSet.decimalDigitCharacterSet.invertedSet].location == NSNotFound) {
                peer.previousFrame = previous;
                [self requestFrame:peer]; return;
            }
        }
    }
    [self respond:peer status:@"404 Not Found" type:@"text/plain" body:nil frameID:nil];
}
- (void)replyWithFrame:(MLSharePeer *)peer {
    NSString *version = @(self.revision).stringValue;
    if (!self.jpeg || [peer.previousFrame isEqual:version])
        [self respond:peer status:@"204 No Content" type:@"image/jpeg" body:nil frameID:nil];
    else [self respond:peer status:@"200 OK" type:@"image/jpeg" body:self.jpeg frameID:version];
}
- (void)requestFrame:(MLSharePeer *)peer {
    NSTimeInterval now = NSProcessInfo.processInfo.systemUptime;
    if (self.encoding) { [self.waiting addObject:peer]; return; }
    if (now - self.lastSample < .12) { [self replyWithFrame:peer]; return; }
    self.lastSample = now;
    unsigned orientation = 0;
    const AVFrame *source = self.frame ? self.frame(&orientation) : NULL;
    if (!source || !source->data[0]) { [self respond:peer status:@"204 No Content" type:@"image/jpeg" body:nil frameID:nil]; return; }
    if (self.jpeg && source->pts != AV_NOPTS_VALUE && source->pts == self.lastPTS && orientation == self.lastOrientation) {
        [self replyWithFrame:peer]; return;
    }
    AVFrame *copy = av_frame_clone(source);
    if (!copy) { [self respond:peer status:@"503 Unavailable" type:@"text/plain" body:nil frameID:nil]; return; }
    self.encoding = YES;
    [self.waiting addObject:peer];
    int64_t pts = copy->pts;
    dispatch_async(self.worker, ^{ @autoreleasepool {
        if (!self.context) self.context = [CIContext contextWithOptions:@{kCIContextCacheIntermediates: @NO}];
        NSData *jpeg = MLShareJPEG(self.context, copy, orientation);
        AVFrame *owned = copy; av_frame_free(&owned);
        dispatch_async(dispatch_get_main_queue(), ^{
            if (!self.listener) return;
            self.encoding = NO;
            if (jpeg) { self.jpeg = jpeg; self.revision++; self.lastPTS = pts; self.lastOrientation = orientation; }
            for (MLSharePeer *client in self.waiting.allObjects) {
                if (jpeg) [self replyWithFrame:client];
                else [self respond:client status:@"503 Unavailable" type:@"text/plain" body:nil frameID:nil];
            }
            [self.waiting removeAllObjects];
        });
    }});
}
@end
