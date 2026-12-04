import AppKit
import Darwin
import SwiftUI

@main
@MainActor
struct MirrorLinkApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var store: MirrorSessionStore
    @StateObject private var updates: AppUpdateStore
    @StateObject private var wireless: WirelessConnectionStore
    @StateObject private var language: LanguageStore
    @StateObject private var tools: DeviceToolsStore
    private let wirelessBackend: WirelessDebugBackend
    @Environment(\.openWindow) private var openWindow

    init() {
        _language = StateObject(wrappedValue: LanguageStore.shared)
        let paths = ToolPaths.discover()
        let backend = WirelessDebugBackend(paths: paths)
        wirelessBackend = backend
        let sessions = MirrorSessionStore(paths: paths, snapshotProvider: { paths, method in
            ADBService(paths: paths).snapshot(method: method, additionalSockets: backend.activeSocket.map { [$0] } ?? [])
        })
        _store = StateObject(wrappedValue: sessions)
        let deviceTools = DeviceToolsStore(paths: sessions.paths)
        _tools = StateObject(wrappedValue: deviceTools)
        sessions.windowToolState = { [weak deviceTools] device in deviceTools?.windowState(for: device) ?? [:] }
        let screenshotEditors = ScreenshotEditors()
        sessions.onWindowToolAction = { [weak deviceTools, weak sessions] action, device in
            switch action {
            case .home: deviceTools?.home(for: device)
            case .drawer: deviceTools?.openAppDrawer(for: device)
            case .swipe: deviceTools?.swipeUpForDrawer(for: device)
            case .screenshot:
                guard let pid = sessions?.windowProcessID(for: device.id),
                      let mirror = NSRunningApplication(processIdentifier: pid) else { return }
                if screenshotEditors.reopen(for: device.id, from: mirror) { return }
                let anchor = NSEvent.mouseLocation
                deviceTools?.captureScreenshot(for: device) { [weak sessions, weak deviceTools] data in
                    guard let sessions, sessions.windowProcessID(for: device.id) == pid else { return }
                    screenshotEditors.open(data, for: device.id, title: sessions.displayName(for: device),
                                           near: anchor, from: mirror) { copied in
                        if copied { deviceTools?.didCopyScreenshot(for: device.id) }
                    }
                }
            case .cancel: deviceTools?.cancel(for: device.id)
            default: break
            }
        }
        sessions.onWindowFileAction = { [weak deviceTools] action, url, device in
            if action == .installAPK { deviceTools?.installAPK(url, to: device, confirmed: true) }
            else if action == .sendFile { deviceTools?.sendFile(url, to: device) }
        }
        let wirelessService = paths.map { WirelessADBService(paths: $0, adbSocket: backend.socket, prepareBackend: { backend.prepare() }) }
        _wireless = StateObject(wrappedValue: WirelessConnectionStore(paths: paths, service: wirelessService) { [weak sessions] device in
            sessions?.connectAndMirror(device)
        })
        _updates = StateObject(wrappedValue: AppUpdateStore(
            activeSessionCount: { [weak sessions] in (sessions?.runningCount ?? 0) + (sessions?.hasPendingReconnect == true ? 1 : 0) },
            stopSessions: { [weak sessions] in sessions?.stopMirroring() }
        ))
    }

    var body: some Scene {
        let _ = language.selection
        // One control window owns all device sessions; reopening must not
        // create another timer/selection UI for the same store.
        Window(L10n.tr("镜连"), id: "main") {
            ContentView(store: store, updates: updates, wireless: wireless)
                .environmentObject(tools)
                .environment(\.locale, language.effectiveLocale)
                .onAppear {
                    appDelegate.store = store
                    appDelegate.updates = updates
                    appDelegate.wireless = wireless
                    appDelegate.tools = tools
                    appDelegate.wirelessBackend = wirelessBackend
                    appDelegate.openMainWindow = { openWindow(id: "main") }
                    store.onShowMainWindow = {
                        openWindow(id: "main")
                        NSApp.activate(ignoringOtherApps: true)
                    }
                }
        }
        .defaultSize(width: 540, height: 400)
        .commands {
            CommandGroup(after: .appInfo) {
                Button(updates.installationPending ? L10n.tr("安装已下载的更新…") : L10n.tr("检查更新…")) {
                    updates.checkForUpdates()
                }
                .disabled(!updates.canCheckForUpdates)
            }
            CommandMenu(L10n.tr("投屏")) {
                Button(L10n.tr("显示主窗口")) { openWindow(id: "main") }
                    .keyboardShortcut("0", modifiers: [.command])
                Divider()
                Button(L10n.tr("无线连接…")) { store.selectConnectionMethod(.wireless); openWindow(id: "main"); wireless.open() }
                    .keyboardShortcut("w", modifiers: [.command, .shift])
                Button(L10n.tr("刷新设备")) { store.refresh(); if store.connectionMethod == .wireless { wireless.discover(preservingServices: true) } }
                    .keyboardShortcut("r", modifiers: [.command])

                Divider()

                Button(L10n.tr("开始全部投屏")) { store.selectAllReadyDevices(); store.startMirroring() }
                    .keyboardShortcut(.return, modifiers: [.command])
                    .disabled(!store.devices.contains { store.canStart(for: $0.id) })

                Button(L10n.tr("停止全部投屏")) { store.stopMirroring() }
                    .keyboardShortcut(".", modifiers: [.command])
                    .disabled(!store.isMirroring && !store.hasPendingReconnect)
            }
        }

        Settings {
            SettingsView(store: store, updates: updates)
                .environmentObject(tools)
                .environment(\.locale, language.effectiveLocale)
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    weak var store: MirrorSessionStore?
    weak var updates: AppUpdateStore?
    weak var wireless: WirelessConnectionStore?
    weak var tools: DeviceToolsStore?
    var wirelessBackend: WirelessDebugBackend?
    var openMainWindow: (() -> Void)?
    private var terminationSignal: DispatchSourceSignal?

    func applicationDidFinishLaunching(_ notification: Notification) {
        signal(SIGTERM, SIG_IGN)
        let source = DispatchSource.makeSignalSource(signal: SIGTERM, queue: .main)
        source.setEventHandler { NSApp.terminate(nil) }
        source.resume()
        terminationSignal = source
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationWillTerminate(_ notification: Notification) {
        tools?.shutdown()
        wireless?.close()
        store?.shutdown()
        wirelessBackend?.stop()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        // A wireless/settings window may still be visible while the main
        // control window is closed. Always target the singleton main scene.
        guard let openMainWindow else { return true }
        openMainWindow()
        sender.activate(ignoringOtherApps: true)
        return false // SwiftUI's openWindow owns creation and restoration.
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        // Closing the control window must not silently stop active mirrors.
        // Dock click / cmd-0 restores it; Quit still shuts down owned children.
        false
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        updates?.shouldAllowTermination() == false ? .terminateCancel : .terminateNow
    }
}
