// Copyright MirrorLink contributors. SPDX-License-Identifier: Apache-2.0
// Compiled into our scrcpy client. Uses its actual Cocoa window, without
// Accessibility access, window tracking, injection, or video overlays.
#import <AppKit/AppKit.h>
#import <objc/runtime.h>
#include <sys/socket.h>
#include <fcntl.h>
#include <unistd.h>
#include "mirrorlink_toolbar.h"
#import "MirrorBrowserShare.h"

@interface MLWindowToolbar : NSObject <NSToolbarDelegate>
@property(nonatomic, weak) NSWindow *window;
@property(nonatomic) NSDictionary *state;
@property(nonatomic) NSMutableDictionary<NSString *, NSButton *> *buttons;
@property(nonatomic) NSMutableDictionary<NSString *, NSToolbarItem *> *items;
@property(nonatomic) dispatch_source_t reader;
@property(nonatomic) int channel;
@property(nonatomic) BOOL closed;
@property(nonatomic) BOOL dialogOpen;
@property(nonatomic) BOOL screenshotKeyDown;
@property(nonatomic) void *screen;
@property(nonatomic) MLCurrentFrame currentFrame;
@property(nonatomic) MLDisplayPower displayPower;
@property(nonatomic) NSBundle *strings;
@property(nonatomic) MLBrowserShare *share;
@property(nonatomic) NSPopover *result;
@property(nonatomic) NSPanel *screenshotToast;
@property(nonatomic) id closeObserver;
@property(nonatomic) NSAlert *activeAlert;
@property(nonatomic) NSSavePanel *activePanel;
@property(nonatomic) NSTitlebarAccessoryViewController *installAccessory;
@property(nonatomic) NSTextField *installLabel;
@property(nonatomic) NSButton *installCancel;
@property(nonatomic) NSProgressIndicator *installSpinner;
@property(nonatomic, copy) void (^alertAnswer)(NSModalResponse);
- (void)send:(NSString *)action path:(NSString *)path;
- (void)receive;
- (void)invalidate;
@end

@implementation MLWindowToolbar
- (NSOpenPanel *)makeOpenPanel { return [NSOpenPanel openPanel]; }
- (NSSavePanel *)makeSavePanel { return [NSSavePanel savePanel]; }
- (NSModalResponse)runFilePanel:(NSSavePanel *)panel {
    // SDL pumps Cocoa events without NSApplication.run. Sheet completion
    // handlers can remain pending after the file panel has already closed.
    // Let AppKit own this panel's modal loop and restore controls on every exit.
    self.activePanel = panel;
    self.dialogOpen = YES;
    [self update];
    NSModalResponse response = NSModalResponseCancel;
    @try {
        response = [panel runModal];
    } @finally {
        [panel orderOut:nil];
        self.activePanel = nil;
        self.dialogOpen = NO;
        [self update];
    }
    return self.closed ? NSModalResponseCancel : response;
}
- (void)presentAlert:(NSAlert *)alert completion:(void (^)(NSModalResponse))completion {
    self.activeAlert = alert;
    self.alertAnswer = completion;
    [alert beginSheetModalForWindow:self.window completionHandler:nil];
    // SDL owns the event loop, not NSApplication.run. Resolve button actions
    // directly instead of relying on AppKit's deferred modal completion cycle.
    for (NSUInteger index = 0; index < alert.buttons.count; index++) {
        NSButton *button = alert.buttons[index];
        button.target = self; button.action = @selector(alertPressed:);
        button.tag = NSAlertFirstButtonReturn + index;
    }
}
- (void)alertPressed:(NSButton *)button {
    NSAlert *alert = self.activeAlert;
    void (^answer)(NSModalResponse) = self.alertAnswer;
    self.alertAnswer = nil; self.activeAlert = nil;
    NSModalResponse response = button.tag;
    [self.window endSheet:alert.window returnCode:response];
    [alert.window orderOut:nil];
    if (answer && !self.closed) answer(response);
}
- (NSString *)text:(NSString *)key {
    id value = self.state[key];
    return [value isKindOfClass:NSString.class] ? value : @"";
}
- (BOOL)flag:(NSString *)key { return [self.state[key] isEqual:@YES]; }
- (NSString *)localized:(NSString *)key {
    return [self.strings localizedStringForKey:key value:key table:nil] ?: key;
}
- (NSArray<NSToolbarItemIdentifier> *)toolbarAllowedItemIdentifiers:(NSToolbar *)toolbar {
    return @[@"home", @"drawer", @"screenshot", @"record", @"sendFile", @"installAPK", @"more"];
}
- (NSArray<NSToolbarItemIdentifier> *)toolbarDefaultItemIdentifiers:(NSToolbar *)toolbar {
    return [self toolbarAllowedItemIdentifiers:toolbar];
}
- (NSToolbarItem *)toolbar:(NSToolbar *)toolbar itemForItemIdentifier:(NSToolbarItemIdentifier)identifier willBeInsertedIntoToolbar:(BOOL)inserted {
    NSDictionary *symbols = @{@"home": @"house", @"drawer": @"square.grid.3x3",
        @"screenshot": @"camera", @"record": @"record.circle", @"sendFile": @"paperplane",
        @"installAPK": @"shippingbox", @"more": @"ellipsis.circle"};
    NSButton *button = [NSButton buttonWithImage:[NSImage imageWithSystemSymbolName:symbols[identifier]
        accessibilityDescription:nil] target:self action:@selector(pressed:)];
    button.bezelStyle = NSBezelStyleTexturedRounded;
    button.imagePosition = NSImageOnly;
    button.identifier = identifier;
    button.frame = NSMakeRect(0, 0, 32, 28);
    button.enabled = NO;
    NSToolbarItem *item = [[NSToolbarItem alloc] initWithItemIdentifier:identifier];
    item.view = button;
    item.visibilityPriority = [identifier isEqualToString:@"more"] ? NSToolbarItemVisibilityPriorityLow : NSToolbarItemVisibilityPriorityHigh;
    self.buttons[identifier] = button;
    self.items[identifier] = item;
    return item;
}
- (void)update {
    for (NSString *key in self.buttons) {
        NSButton *button = self.buttons[key];
        NSString *title = [key isEqual:@"more"] && self.share ? [self localized:@"浏览器旁观中"] :
            [self text:[key stringByAppendingString:@"Title"]];
        button.toolTip = title;
        [button setAccessibilityLabel:title];
        self.items[key].label = title;
        self.items[key].paletteLabel = title;
        self.items[key].toolTip = title;
        BOOL enabled = [self flag:@"ready"] && !self.closed && !self.dialogOpen;
        if ([key isEqualToString:@"home"] || [key isEqualToString:@"drawer"] ||
            [key isEqualToString:@"sendFile"] || [key isEqualToString:@"installAPK"]) {
            enabled &= [self flag:@"controlAllowed"] && ![self flag:@"busy"];
        } else if ([key isEqualToString:@"screenshot"]) {
            enabled &= ![self flag:@"busy"];
        } else if ([key isEqualToString:@"record"]) {
            enabled = !self.closed && !self.dialogOpen && [self flag:@"recordAllowed"];
            button.image = [NSImage imageWithSystemSymbolName:[self flag:@"recording"] ? @"stop.circle.fill" : @"record.circle" accessibilityDescription:title];
            button.contentTintColor = [self flag:@"recording"] ? NSColor.systemRedColor : nil;
        } else if ([key isEqualToString:@"more"] && self.share) {
            button.image = [NSImage imageWithSystemSymbolName:@"dot.radiowaves.left.and.right" accessibilityDescription:nil];
            button.contentTintColor = NSColor.systemGreenColor;
            self.items[key].visibilityPriority = NSToolbarItemVisibilityPriorityHigh;
        } else if ([key isEqualToString:@"more"] && [self flag:@"busy"]) {
            button.image = [NSImage imageWithSystemSymbolName:@"hourglass" accessibilityDescription:title];
            button.toolTip = [self text:@"status"];
        } else if ([key isEqualToString:@"more"]) {
            button.image = [NSImage imageWithSystemSymbolName:@"ellipsis.circle" accessibilityDescription:title];
        }
        if ([key isEqualToString:@"more"] && !self.share) {
            button.contentTintColor = nil;
            self.items[key].visibilityPriority = NSToolbarItemVisibilityPriorityLow;
        }
        button.enabled = enabled;
    }
    [self updateInstallStatus];
}
- (void)updateInstallStatus {
    NSString *status = [self text:@"installStatus"];
    if (!self.installAccessory && status.length && self.window) {
        NSTitlebarAccessoryViewController *accessory = [NSTitlebarAccessoryViewController new];
        accessory.layoutAttribute = NSLayoutAttributeBottom;
        accessory.automaticallyAdjustsSize = NO;
        accessory.view = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 400, 32)];
        accessory.view.autoresizingMask = NSViewWidthSizable;
        NSTextField *label = [NSTextField labelWithString:@""];
        label.font = [NSFont systemFontOfSize:12];
        label.lineBreakMode = NSLineBreakByTruncatingTail;
        NSButton *cancel = [NSButton buttonWithTitle:@"" target:self action:@selector(cancelOperation:)];
        cancel.bezelStyle = NSBezelStyleRounded;
        NSProgressIndicator *spinner = [NSProgressIndicator new];
        spinner.style = NSProgressIndicatorStyleSpinning;
        spinner.controlSize = NSControlSizeSmall;
        spinner.displayedWhenStopped = NO;
        for (NSView *view in @[label, cancel, spinner]) {
            view.translatesAutoresizingMaskIntoConstraints = NO;
            [accessory.view addSubview:view];
        }
        [NSLayoutConstraint activateConstraints:@[
            [spinner.leadingAnchor constraintEqualToAnchor:accessory.view.leadingAnchor constant:12],
            [spinner.centerYAnchor constraintEqualToAnchor:accessory.view.centerYAnchor],
            [spinner.widthAnchor constraintEqualToConstant:14], [spinner.heightAnchor constraintEqualToConstant:14],
            [label.leadingAnchor constraintEqualToAnchor:spinner.trailingAnchor constant:8],
            [label.centerYAnchor constraintEqualToAnchor:accessory.view.centerYAnchor],
            [label.trailingAnchor constraintEqualToAnchor:cancel.leadingAnchor constant:-8],
            [cancel.trailingAnchor constraintEqualToAnchor:accessory.view.trailingAnchor constant:-8],
            [cancel.centerYAnchor constraintEqualToAnchor:accessory.view.centerYAnchor],
            [cancel.widthAnchor constraintEqualToConstant:80]
        ]];
        self.installAccessory = accessory; self.installLabel = label;
        self.installCancel = cancel; self.installSpinner = spinner;
        [self.window addTitlebarAccessoryViewController:accessory];
    }
    self.installAccessory.hidden = self.closed || !status.length;
    self.installLabel.stringValue = status;
    self.installLabel.toolTip = status;
    self.installLabel.textColor = [self flag:@"isError"] ? NSColor.systemRedColor : NSColor.labelColor;
    self.installCancel.title = [self text:@"cancelOperationTitle"];
    self.installCancel.hidden = ![self flag:@"busy"];
    self.installCancel.enabled = !self.closed && [self flag:@"busy"];
    if ([self flag:@"busy"] && status.length && !self.closed) [self.installSpinner startAnimation:nil];
    else [self.installSpinner stopAnimation:nil];
}
- (void)receive {
    char bytes[8192];
    ssize_t length;
    while ((length = recv(self.channel, bytes, sizeof(bytes), MSG_DONTWAIT)) > 0) {
        if (length >= sizeof(bytes)) continue;
        NSDictionary *message = [NSJSONSerialization JSONObjectWithData:[NSData dataWithBytes:bytes length:length] options:0 error:nil];
        if (![message isKindOfClass:NSDictionary.class] || ![message[@"type"] isEqual:@"state"]) continue;
        NSString *previous = [self text:@"resultID"];
        NSString *previousStatus = [self text:@"status"];
        NSString *previousCopy = [self text:@"copiedScreenshotID"];
        BOOL wasBusy = [self flag:@"busy"];
        BOOL wasError = [self flag:@"isError"];
        if (![self.state[@"language"] isEqual:message[@"language"]] && [message[@"language"] isKindOfClass:NSString.class]) {
            NSString *code = [message[@"language"] isEqual:@"en"] ? @"en" : @"zh-Hans";
            NSURL *resources = [NSBundle.mainBundle URLForResource:code withExtension:@"lproj"];
            self.strings = resources ? [NSBundle bundleWithURL:resources] : nil;
        }
        self.state = message;
        if (![self flag:@"ready"] && self.share) [self stopSharing:nil];
        [self update];
        NSString *copy = [self text:@"copiedScreenshotID"];
        if (previous.length && copy.length && ![previousCopy isEqual:copy]) {
            [self showScreenshotToast:[self text:@"copiedTitle"]];
        }
        NSString *current = [self text:@"resultID"];
        BOOL resultChanged = ![current isEqual:previous];
        BOOL statusChanged = resultChanged || wasBusy != [self flag:@"busy"] ||
            ![previousStatus isEqual:[self text:@"status"]] || wasError != [self flag:@"isError"];
        // Routine actions should leave the phone picture unobstructed. Progress
        // and results remain available in More; only a new failure opens it.
        BOOL newFailure = [self flag:@"isError"] && ![self flag:@"busy"] &&
            ![self text:@"installStatus"].length && (resultChanged || !wasError);
        if (previous.length && current.length && statusChanged &&
            (self.result.shown || newFailure) && [self text:@"status"].length && !self.dialogOpen) {
            [self showResult];
        }
    }
}
- (void)send:(NSString *)action path:(NSString *)path {
    if (self.closed) return;
    NSMutableDictionary *message = [@{@"action": action} mutableCopy];
    if (path) message[@"path"] = path;
    NSData *data = [NSJSONSerialization dataWithJSONObject:message options:0 error:nil];
    if (data.length > 0 && data.length < 8192) {
        ssize_t sent = send(self.channel, data.bytes, data.length, MSG_DONTWAIT);
        if (sent != data.length) {
            self.state = @{};
            [self update];
        }
    }
}
- (void)hideScreenshotToast {
    if (!self.screenshotToast) return;
    [self.window removeChildWindow:self.screenshotToast];
    [self.screenshotToast orderOut:nil];
    self.screenshotToast = nil;
}
- (void)showScreenshotToast:(NSString *)message {
    if (!message.length || !self.window.visible) return;
    [self hideScreenshotToast];
    NSTextField *label = [NSTextField labelWithString:message];
    label.font = [NSFont systemFontOfSize:13 weight:NSFontWeightMedium];
    label.textColor = NSColor.whiteColor;
    label.alignment = NSTextAlignmentCenter;
    label.lineBreakMode = NSLineBreakByTruncatingTail;
    NSRect layout = [self.window convertRectToScreen:self.window.contentLayoutRect];
    CGFloat width = MIN(NSWidth(layout), label.intrinsicContentSize.width + 28);
    NSRect frame = NSMakeRect(round(NSMidX(layout) - width / 2), NSMaxY(layout) - 46, width, 32);
    NSPanel *panel = [[NSPanel alloc] initWithContentRect:frame
        styleMask:NSWindowStyleMaskBorderless | NSWindowStyleMaskNonactivatingPanel
        backing:NSBackingStoreBuffered defer:NO];
    panel.opaque = NO;
    panel.backgroundColor = NSColor.clearColor;
    panel.ignoresMouseEvents = YES;
    panel.hidesOnDeactivate = NO;
    panel.hasShadow = YES;
    panel.contentView.wantsLayer = YES;
    panel.contentView.layer.cornerRadius = 16;
    panel.contentView.layer.backgroundColor = [NSColor colorWithWhite:0.13 alpha:0.94].CGColor;
    label.frame = NSMakeRect(8, round((32 - label.intrinsicContentSize.height) / 2), width - 16, label.intrinsicContentSize.height);
    [panel.contentView addSubview:label];
    self.screenshotToast = panel;
    [self.window addChildWindow:panel ordered:NSWindowAbove];
    [panel orderFront:nil];
    NSAccessibilityPostNotificationWithUserInfo(label, NSAccessibilityAnnouncementRequestedNotification,
        @{NSAccessibilityAnnouncementKey: message, NSAccessibilityPriorityKey: @(NSAccessibilityPriorityMedium)});
    __weak MLWindowToolbar *weakOwner = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 1500 * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{
        if (weakOwner.screenshotToast == panel) [weakOwner hideScreenshotToast];
    });
}
- (void)pressed:(NSButton *)sender {
    if (!sender.enabled || self.closed) return;
    [self.result close];
    // Closing is animated: isShown may remain true until AppKit finishes.
    // Forget it immediately so the next action cannot reopen the old popover.
    self.result = nil;
    NSString *action = sender.identifier;
    if ([action isEqual:@"screenshot"]) {
        [self showScreenshotToast:[self text:@"capturingTitle"]];
        if (@available(macOS 14.0, *)) {
            NSRunningApplication *host = [NSRunningApplication runningApplicationWithProcessIdentifier:getppid()];
            if (host) [NSApp yieldActivationToApplication:host];
        }
    }
    if ([action isEqual:@"record"]) { [self confirmRecording]; return; }
    if ([action isEqual:@"more"]) { [self showMenu:sender]; return; }
    if ([action isEqual:@"sendFile"] || [action isEqual:@"installAPK"]) {
        [self chooseFile:[action isEqual:@"installAPK"]]; return;
    }
    [self send:action path:nil];
}
- (BOOL)handleScreenshotKey:(const SDL_KeyboardEvent *)event {
    if (event->key != SDLK_S || self.closed) return NO;
    if (event->type == SDL_EVENT_KEY_UP) {
        BOOL handled = self.screenshotKeyDown;
        self.screenshotKeyDown = NO;
        return handled;
    }
    if (event->type != SDL_EVENT_KEY_DOWN || !self.window.isKeyWindow || self.dialogOpen ||
        !(event->mod & SDL_KMOD_GUI) || !(event->mod & SDL_KMOD_SHIFT) || event->mod & (SDL_KMOD_ALT | SDL_KMOD_CTRL)) return NO;
    self.screenshotKeyDown = YES;
    if (!event->repeat && self.buttons[@"screenshot"].enabled) [self pressed:self.buttons[@"screenshot"]];
    return YES;
}
- (void)screenPower:(NSMenuItem *)sender {
    if (self.closed || ![self flag:@"controlAllowed"] || !self.displayPower) return;
    BOOL on = sender.tag != 0;
    BOOL queued = self.displayPower(self.screen, on);
    NSString *message = queued ? (on ? @"已请求点亮手机屏幕" : @"已请求熄灭手机屏幕") : @"屏幕控制未发送，请检查投屏连接。";
    [self showScreenshotToast:[self localized:message]];
}
- (NSData *)viewerPage {
    NSURL *url = [NSBundle.mainBundle URLForResource:@"BrowserViewer" withExtension:@"html"];
    if (!url) return nil;
    NSMutableString *page = [[NSString stringWithContentsOfURL:url encoding:NSUTF8StringEncoding error:nil] mutableCopy];
    NSDictionary *labels = @{@"title": @"镜连旁观", @"readOnly": @"只读 · 无音频", @"picture": @"手机投屏画面",
        @"waiting": @"正在等待手机画面…", @"ended": @"旁观已结束或网络已断开。", @"retry": @"重新连接"};
    for (NSString *marker in labels) {
        NSString *value = [[[[self localized:labels[marker]] stringByReplacingOccurrencesOfString:@"&" withString:@"&amp;"]
            stringByReplacingOccurrencesOfString:@"<" withString:@"&lt;"] stringByReplacingOccurrencesOfString:@"\"" withString:@"&quot;"];
        [page replaceOccurrencesOfString:[NSString stringWithFormat:@"{{%@}}", marker] withString:value options:0 range:NSMakeRange(0, page.length)];
    }
    [page replaceOccurrencesOfString:@"{{language}}" withString:[[self text:@"language"] isEqual:@"en"] ? @"en" : @"zh-Hans"
                              options:0 range:NSMakeRange(0, page.length)];
    return [page dataUsingEncoding:NSUTF8StringEncoding];
}
- (void)beginSharing:(id)sender {
    if (self.closed || self.dialogOpen || self.share || ![self flag:@"ready"]) return;
    NSAlert *alert = [NSAlert new];
    alert.messageText = [self localized:@"分享这台手机的画面？"];
    alert.informativeText = [NSString stringWithFormat:@"%@\n%@", [self localized:@"同网持链接者可看画面，传输未加密。仅在可信网络分享。"],
                             [self localized:@"结束旁观、关闭投屏或满一小时后，链接失效。"]];
    [alert addButtonWithTitle:[self localized:@"开始并复制链接"]];
    [alert addButtonWithTitle:[self text:@"cancelTitle"]];
    self.dialogOpen = YES; [self update];
    __weak MLWindowToolbar *weakSelf = self;
    [self presentAlert:alert completion:^(NSModalResponse answer) {
        MLWindowToolbar *owner = weakSelf;
        owner.dialogOpen = NO; [owner update];
        if (answer != NSAlertFirstButtonReturn || !owner || owner.closed || ![owner flag:@"ready"] || owner.share) return;
        owner.share = [[MLBrowserShare alloc] initWithPage:owner.viewerPage frame:^const struct AVFrame *(unsigned *orientation) {
            MLWindowToolbar *window = weakSelf;
            return window && !window.closed && window.currentFrame ? window.currentFrame(window.screen, orientation) : NULL;
        }];
        [owner update];
        [owner.share startWithChange:^(MLShareStatus status) {
            MLWindowToolbar *window = weakSelf;
            if (!window || window.closed) return;
            if (status == MLShareReady) [window copyShareLink:nil];
            else {
                window.share = nil;
                if (status == MLShareExpired) [window showScreenshotToast:[window localized:@"旁观已到期，链接已失效。"]];
                else [window showShareFailure];
            }
            [window update];
        }];
    }];
}
- (void)showShareFailure {
    // Network permission, address selection and interface changes can all end a share.
    NSString *message = [self localized:@"旁观不可用，请检查局域网连接和本地网络权限。"];
    [self showScreenshotToast:message];
}
- (void)copyShareLink:(id)sender {
    NSString *url = self.share.URL.absoluteString;
    if (!url.length || self.closed) return;
    NSPasteboard *board = NSPasteboard.generalPasteboard;
    [board clearContents];
    BOOL copied = [board setString:url forType:NSPasteboardTypeString];
    [self showScreenshotToast:[self localized:copied ? @"旁观链接已复制，可发给同网同事。" : @"复制失败，请在更多菜单中重试。"]];
}
- (void)stopSharing:(id)sender {
    [self.share stop]; self.share = nil;
    [self update];
    if (sender) [self showScreenshotToast:[self localized:@"旁观已结束，链接已失效。"]];
}
- (void)chooseFile:(BOOL)apk {
    NSOpenPanel *panel = [self makeOpenPanel];
    panel.title = [self text:apk ? @"chooseAPKTitle" : @"chooseFileTitle"];
    panel.prompt = [self text:apk ? @"installAPKTitle" : @"sendPrompt"];
    panel.message = [self text:apk ? @"installExplanation" : @"sendExplanation"];
    panel.canChooseDirectories = NO; panel.allowsMultipleSelection = NO;
    if (apk) panel.allowedFileTypes = @[@"apk"];
    NSModalResponse choice = [self runFilePanel:panel];
    if (self.closed || choice != NSModalResponseOK || !panel.URL.isFileURL) return;
    NSURL *url = panel.URL;
    if ([url.pathExtension.lowercaseString isEqual:@"apk"]) {
        self.dialogOpen = YES;
        [self update];
        NSAlert *alert = [[NSAlert alloc] init];
        alert.messageText = [self text:@"installTitle"];
        alert.informativeText = [NSString stringWithFormat:@"%@\n\n%@", url.lastPathComponent, [self text:@"installExplanation"]];
        [alert addButtonWithTitle:[self text:@"installConfirm"]];
        [alert addButtonWithTitle:[self text:@"cancelTitle"]];
        __weak MLWindowToolbar *weakSelf = self;
        [self presentAlert:alert completion:^(NSModalResponse response) {
            MLWindowToolbar *owner = weakSelf;
            if (!owner || owner.closed) return;
            owner.dialogOpen = NO;
            if (response == NSAlertFirstButtonReturn) [owner send:@"installAPK" path:url.path];
            [owner update];
        }];
    } else if (!apk) { [self send:@"sendFile" path:url.path]; }
}
- (void)confirmRecording {
    BOOL stopping = [self flag:@"recording"];
    self.dialogOpen = YES;
    [self update];
    NSAlert *alert = [[NSAlert alloc] init];
    self.activeAlert = alert;
    alert.messageText = [self text:stopping ? @"stopTitle" : @"startTitle"];
    alert.informativeText = [self text:stopping ? @"stopExplanation" : @"startExplanation"];
    [alert addButtonWithTitle:[self text:stopping ? @"stopConfirm" : @"startConfirm"]];
    [alert addButtonWithTitle:[self text:@"cancelTitle"]];
    __weak MLWindowToolbar *weakSelf = self;
    [self presentAlert:alert completion:^(NSModalResponse response) {
        MLWindowToolbar *owner = weakSelf;
        if (!owner || owner.closed) return;
        owner.activeAlert = nil;
        if (response != NSAlertFirstButtonReturn) {
            owner.dialogOpen = NO; [owner update]; return;
        }
        if (stopping) {
            owner.dialogOpen = NO;
            [owner send:@"recordStop" path:nil];
            [owner update];
        } else {
            NSSavePanel *panel = [owner makeSavePanel];
            panel.title = [owner text:@"saveRecordingTitle"];
            panel.allowedFileTypes = @[@"mp4"];
            panel.canCreateDirectories = YES;
            NSString *directory = [owner text:@"directory"];
            if (directory.length) panel.directoryURL = [NSURL fileURLWithPath:directory isDirectory:YES];
            panel.nameFieldStringValue = [NSString stringWithFormat:@"MirrorLink-Recording-%.0f.mp4", NSDate.date.timeIntervalSince1970];
            NSModalResponse choice = [owner runFilePanel:panel];
            if (!owner.closed && choice == NSModalResponseOK && panel.URL.isFileURL) {
                [owner send:@"recordStart" path:panel.URL.path];
            }
        }
    }];
}
- (void)showResult {
    if (!self.window.visible || self.closed) return;
    [self.result close];
    NSViewController *content = [[NSViewController alloc] init];
    NSTextField *text = [NSTextField wrappingLabelWithString:[self text:@"status"]];
    text.font = [NSFont systemFontOfSize:12];
    text.textColor = [self flag:@"isError"] ? NSColor.systemRedColor : NSColor.labelColor;
    CGFloat height = MAX(44, MIN(300, [text sizeThatFits:NSMakeSize(276, CGFLOAT_MAX)].height));
    CGFloat footer = [self flag:@"busy"] ? 36 : 0;
    text.frame = NSMakeRect(12, 12 + footer, 276, height);
    NSView *view = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 300, height + 24 + footer)];
    [view addSubview:text];
    if (footer) {
        NSButton *cancel = [NSButton buttonWithTitle:[self text:@"cancelOperationTitle"] target:self action:@selector(cancelOperation:)];
        cancel.frame = NSMakeRect(172, 8, 116, 28); [view addSubview:cancel];
    }
    content.view = view;
    self.result = [[NSPopover alloc] init];
    self.result.contentViewController = content;
    self.result.behavior = NSPopoverBehaviorTransient;
    NSButton *anchor = self.buttons[@"more"];
    [self.result showRelativeToRect:anchor.bounds ofView:anchor preferredEdge:NSRectEdgeMinY];
}
- (void)showMenu:(NSButton *)sender {
    NSMenu *menu = [[NSMenu alloc] init];
    NSMenuItem *devices = [[NSMenuItem alloc] initWithTitle:[self text:@"showMainTitle"] action:@selector(showMain:) keyEquivalent:@""];
    devices.target = self; devices.enabled = !self.closed;
    [menu addItem:devices];
    [menu addItem:NSMenuItem.separatorItem];
    for (NSNumber *on in @[@NO, @YES]) {
        NSMenuItem *power = [menu addItemWithTitle:[self localized:on.boolValue ? @"点亮手机屏幕" : @"熄灭手机屏幕"]
                                           action:@selector(screenPower:) keyEquivalent:@""];
        power.target = self; power.tag = on.integerValue; power.enabled = [self flag:@"controlAllowed"];
    }
    [menu addItem:NSMenuItem.separatorItem];
    if (self.share) {
        NSMenuItem *copy = [menu addItemWithTitle:[self localized:@"复制旁观链接"] action:@selector(copyShareLink:) keyEquivalent:@""];
        copy.target = self; copy.enabled = self.share.URL != nil;
        [menu addItemWithTitle:[self localized:@"结束浏览器旁观"] action:@selector(stopSharing:) keyEquivalent:@""].target = self;
    } else {
        [menu addItemWithTitle:[self localized:@"开始浏览器旁观…"] action:@selector(beginSharing:) keyEquivalent:@""].target = self;
    }
    [menu addItem:NSMenuItem.separatorItem];
    if ([self flag:@"busy"]) {
        NSMenuItem *progress = [[NSMenuItem alloc] initWithTitle:[self text:@"status"] action:nil keyEquivalent:@""];
        progress.enabled = NO; [menu addItem:progress];
        NSMenuItem *cancel = [[NSMenuItem alloc] initWithTitle:[self text:@"cancelOperationTitle"] action:@selector(cancelOperation:) keyEquivalent:@""];
        cancel.target = self; [menu addItem:cancel];
        [menu addItem:NSMenuItem.separatorItem];
    }
    NSMenuItem *swipe = [[NSMenuItem alloc] initWithTitle:[self text:@"swipeTitle"] action:@selector(swipe:) keyEquivalent:@""];
    swipe.target = self;
    swipe.enabled = [self flag:@"controlAllowed"] && ![self flag:@"busy"];
    [menu addItem:swipe];
    [menu addItem:NSMenuItem.separatorItem];
    NSMenuItem *recording = [[NSMenuItem alloc] initWithTitle:[self text:@"showRecordingTitle"] action:@selector(reveal:) keyEquivalent:@""];
    recording.target = self;
    recording.representedObject = [self text:@"recordingPath"];
    recording.enabled = [self text:@"recordingPath"].length > 0;
    [menu addItem:recording];
    NSMenuItem *status = [[NSMenuItem alloc] initWithTitle:[self text:@"statusTitle"] action:@selector(result:) keyEquivalent:@""];
    status.target = self;
    status.enabled = [self text:@"status"].length > 0;
    [menu addItem:status];
    menu.autoenablesItems = NO;
    [menu popUpMenuPositioningItem:nil atLocation:NSMakePoint(0, -4) inView:sender];
}
- (void)swipe:(id)sender { if ([self flag:@"controlAllowed"] && ![self flag:@"busy"]) [self send:@"swipe" path:nil]; }
- (void)showMain:(id)sender { if (!self.closed) [self send:@"showMain" path:nil]; }
- (void)cancelOperation:(id)sender { [self send:@"cancel" path:nil]; }
- (void)reveal:(NSMenuItem *)sender {
    NSString *path = sender.representedObject;
    if ([path isKindOfClass:NSString.class] && path.isAbsolutePath) [[NSWorkspace sharedWorkspace] activateFileViewerSelectingURLs:@[[NSURL fileURLWithPath:path]]];
}
- (void)result:(id)sender { [self showResult]; }
- (void)invalidate {
    if (self.closed) return;
    self.closed = YES;
    [self.share stop]; self.share = nil; self.screen = NULL;
    [self hideScreenshotToast];
    [self.activePanel cancel:nil];
    self.activeAlert = nil;
    self.alertAnswer = nil;
    [self.result close];
    [self update];
    if (self.reader) { dispatch_source_cancel(self.reader); self.reader = nil; }
    if (self.closeObserver) { [NSNotificationCenter.defaultCenter removeObserver:self.closeObserver]; self.closeObserver = nil; }
}
@end

static const char associationKey;
void mirrorlink_toolbar_install(SDL_Window *window, void *screen, MLCurrentFrame frame, MLDisplayPower power) {
    const char *enabled = getenv("MIRRORLINK_WINDOW_CONTROLS");
    if (!enabled || strcmp(enabled, "1")) return;
    int kind = 0; socklen_t length = sizeof(kind);
    if (getsockopt(STDIN_FILENO, SOL_SOCKET, SO_TYPE, &kind, &length) || kind != SOCK_DGRAM) return;
    NSWindow *native = (__bridge NSWindow *)SDL_GetPointerProperty(SDL_GetWindowProperties(window), SDL_PROP_WINDOW_COCOA_WINDOW_POINTER, NULL);
    if (!native || objc_getAssociatedObject(native, &associationKey)) return;
    int channel = dup(STDIN_FILENO);
    if (channel < 0) return;
    fcntl(channel, F_SETFD, FD_CLOEXEC);
    fcntl(channel, F_SETFL, O_NONBLOCK);
    MLWindowToolbar *owner = [[MLWindowToolbar alloc] init];
    owner.channel = channel; owner.window = native; owner.state = @{};
    owner.screen = screen; owner.currentFrame = frame; owner.displayPower = power;
    owner.buttons = [NSMutableDictionary dictionary]; owner.items = [NSMutableDictionary dictionary];
    NSToolbar *toolbar = [[NSToolbar alloc] initWithIdentifier:@"MirrorLink.PhoneControls"];
    toolbar.delegate = owner; toolbar.displayMode = NSToolbarDisplayModeIconOnly;
    toolbar.allowsUserCustomization = NO; toolbar.autosavesConfiguration = NO;
    native.titleVisibility = NSWindowTitleVisible;
    native.toolbarStyle = NSWindowToolbarStyleExpanded;
    native.toolbar = toolbar;
    objc_setAssociatedObject(native, &associationKey, owner, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    owner.reader = dispatch_source_create(DISPATCH_SOURCE_TYPE_READ, channel, 0, dispatch_get_main_queue());
    __weak MLWindowToolbar *weakOwner = owner;
    dispatch_source_set_event_handler(owner.reader, ^{ [weakOwner receive]; });
    dispatch_source_set_cancel_handler(owner.reader, ^{ close(channel); });
    dispatch_resume(owner.reader);
    owner.closeObserver = [NSNotificationCenter.defaultCenter addObserverForName:NSWindowWillCloseNotification object:native queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) { [weakOwner invalidate]; }];
    [owner send:@"ready" path:nil];
}
bool mirrorlink_toolbar_key(SDL_Window *window, const SDL_KeyboardEvent *event) {
    if (event->key != SDLK_S) return false;
    NSWindow *native = (__bridge NSWindow *)SDL_GetPointerProperty(SDL_GetWindowProperties(window), SDL_PROP_WINDOW_COCOA_WINDOW_POINTER, NULL);
    MLWindowToolbar *owner = objc_getAssociatedObject(native, &associationKey);
    return [owner handleScreenshotKey:event];
}
void mirrorlink_toolbar_remove(SDL_Window *window) {
    NSWindow *native = (__bridge NSWindow *)SDL_GetPointerProperty(SDL_GetWindowProperties(window), SDL_PROP_WINDOW_COCOA_WINDOW_POINTER, NULL);
    MLWindowToolbar *owner = objc_getAssociatedObject(native, &associationKey);
    [owner invalidate];
    if (owner) native.toolbar = nil;
    objc_setAssociatedObject(native, &associationKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
