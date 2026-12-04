import AppKit
import Combine

@MainActor
final class ScreenshotEditors {
    private var openEditors: [String: ScreenshotEditor] = [:]

    func reopen(for deviceID: String, from mirror: NSRunningApplication) -> Bool {
        guard let editor = openEditors[deviceID] else { return false }
        editor.show(from: mirror)
        return true
    }

    func open(_ png: Data, for deviceID: String, title: String, near point: CGPoint, from mirror: NSRunningApplication,
              completion: @escaping (Bool) -> Void) {
        guard !reopen(for: deviceID, from: mirror), let markup = ScreenshotMarkup(png: png) else { return }
        let editor = ScreenshotEditor(markup: markup, title: title, near: point) { [weak self] copied in
            self?.openEditors.removeValue(forKey: deviceID)
            completion(copied)
        }
        openEditors[deviceID] = editor
        editor.show(from: mirror)
    }
}

@MainActor
private final class ScreenshotWindow: NSWindow {
    var copyImage: (() -> Void)?
    var undoMarkup: (() -> Void)?

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        let typing = firstResponder as? NSTextView
        if flags.contains(.command), !flags.contains(.shift), (event.keyCode == 36 || event.keyCode == 76),
           typing?.hasMarkedText() != true {
            copyImage?()
            return true
        }
        if flags == .command, event.charactersIgnoringModifiers?.lowercased() == "z", typing == nil {
            undoMarkup?()
            return true
        }
        return super.performKeyEquivalent(with: event)
    }

    override func cancelOperation(_ sender: Any?) { performClose(sender) }
}

@MainActor
private final class ScreenshotEditor: NSObject, NSWindowDelegate {
    private let window: ScreenshotWindow
    private let canvas: ScreenshotCanvas
    private let undoButton = NSButton()
    private let copyButton = NSButton()
    private let cancelButton = NSButton()
    private let deviceTitle: String
    private var mirror: NSRunningApplication?
    private var languageChanges: AnyCancellable?
    private let hint = NSTextField(labelWithString: "")
    private let tools = NSSegmentedControl()
    private let inkButton = NSPopUpButton(frame: .zero, pullsDown: false)
    private let completion: (Bool) -> Void
    private var copying = false
    private var closed = false
    private var copied = false

    init(markup: ScreenshotMarkup, title: String, near point: CGPoint, completion: @escaping (Bool) -> Void) {
        canvas = ScreenshotCanvas(markup: markup)
        self.completion = completion
        deviceTitle = title
        let screen = NSScreen.screens.first { $0.frame.contains(point) } ?? NSScreen.main
        let space = screen?.visibleFrame ?? CGRect(x: 0, y: 0, width: 1024, height: 768)
        let scale = min(1, min((space.height - 132) / markup.bounds.height,
                               (space.width * 0.86 - 24) / markup.bounds.width))
        let size = CGSize(width: min(space.width, max(460, ceil(markup.bounds.width * scale) + 24)),
                          height: min(space.height - 32, max(220, ceil(markup.bounds.height * scale) + 90)))
        window = ScreenshotWindow(contentRect: CGRect(origin: .zero, size: size),
                                  styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: false)
        super.init()
        window.isReleasedWhenClosed = false
        window.isRestorable = false
        window.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
        window.contentMinSize = CGSize(width: 450, height: 200)
        let frame = window.frame
        let x = max(space.minX, min(point.x - frame.width / 2, space.maxX - frame.width))
        window.setFrameOrigin(CGPoint(x: x, y: space.midY - frame.height / 2))
        window.delegate = self
        configureViews()
        window.copyImage = { [weak self] in self?.confirm() }
        window.undoMarkup = { [weak self] in self?.undo() }
        canvas.onChange = { [weak self] in self?.refresh() }
        updateLanguage()
        languageChanges = LanguageStore.shared.objectWillChange.receive(on: DispatchQueue.main).sink { [weak self] in
            self?.updateLanguage()
        }
    }

    private func configureViews() {
        let content = NSView()
        window.contentView = content
        tools.segmentCount = ScreenshotTool.allCases.count
        tools.trackingMode = .selectOne
        tools.segmentStyle = .rounded
        tools.target = self
        tools.action = #selector(changeTool)
        for tool in ScreenshotTool.allCases {
            let i = tool.rawValue
            tools.setWidth(34, forSegment: i)
        }
        tools.selectedSegment = canvas.tool.rawValue

        let colors: [NSColor] = [
            canvas.ink, NSColor(srgbRed: 1, green: 0.84, blue: 0.12, alpha: 1),
            NSColor(srgbRed: 0.16, green: 0.62, blue: 1, alpha: 1), .white
        ]
        for (i, color) in colors.enumerated() {
            let swatch = NSImage(size: CGSize(width: 14, height: 14), flipped: false) { rect in
                let path = NSBezierPath(ovalIn: rect.insetBy(dx: 1, dy: 1))
                color.setFill()
                path.fill()
                NSColor.black.withAlphaComponent(0.25).setStroke()
                path.stroke()
                return true
            }
            inkButton.addItem(withTitle: String(i))
            inkButton.lastItem?.image = swatch
            inkButton.lastItem?.representedObject = color
        }
        inkButton.target = self
        inkButton.action = #selector(changeInk)

        undoButton.bezelStyle = .rounded
        undoButton.image = NSImage(systemSymbolName: "arrow.uturn.backward", accessibilityDescription: L10n.tr("撤销标注"))
        undoButton.imagePosition = .imageOnly
        undoButton.target = self
        undoButton.action = #selector(undo)
        cancelButton.target = self
        cancelButton.action = #selector(closeEditor)
        cancelButton.bezelStyle = .rounded
        copyButton.bezelStyle = .rounded
        copyButton.target = self
        copyButton.action = #selector(confirm)
        copyButton.keyEquivalent = "\r"
        window.defaultButtonCell = copyButton.cell as? NSButtonCell

        let bar = NSStackView(views: [tools, inkButton, undoButton, NSView(), cancelButton, copyButton])
        bar.orientation = .horizontal
        bar.alignment = .centerY
        bar.spacing = 6
        hint.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
        hint.textColor = .secondaryLabelColor
        hint.lineBreakMode = .byTruncatingTail
        for view in [canvas, hint, bar] {
            view.translatesAutoresizingMaskIntoConstraints = false
            content.addSubview(view)
        }
        NSLayoutConstraint.activate([
            canvas.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            canvas.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            canvas.topAnchor.constraint(equalTo: content.topAnchor),
            hint.topAnchor.constraint(equalTo: canvas.bottomAnchor, constant: 7),
            hint.leadingAnchor.constraint(equalTo: bar.leadingAnchor),
            hint.trailingAnchor.constraint(equalTo: bar.trailingAnchor),
            bar.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 12),
            bar.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -12),
            bar.topAnchor.constraint(equalTo: hint.bottomAnchor, constant: 3),
            bar.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -8)
        ])
        window.initialFirstResponder = canvas
    }

    private func updateLanguage() {
        window.title = L10n.tr("截图标注 · %@", deviceTitle)
        for tool in ScreenshotTool.allCases {
            tools.setImage(NSImage(systemSymbolName: tool.symbol, accessibilityDescription: tool.label), forSegment: tool.rawValue)
            tools.setToolTip(tool.label, forSegment: tool.rawValue)
        }
        tools.setAccessibilityLabel(L10n.tr("标注工具"))
        let colors = [L10n.tr("红色"), L10n.tr("黄色"), L10n.tr("蓝色"), L10n.tr("白色")]
        for (item, label) in zip(inkButton.itemArray, colors) { item.title = label }
        inkButton.toolTip = L10n.tr("标注颜色")
        inkButton.setAccessibilityLabel(inkButton.toolTip)
        undoButton.toolTip = L10n.tr("撤销标注") + " (⌘Z)"
        undoButton.setAccessibilityLabel(L10n.tr("撤销标注"))
        cancelButton.title = L10n.tr("取消")
        copyButton.title = L10n.tr("复制截图")
        copyButton.toolTip = copyButton.title + " (↩)"
        canvas.updateLanguage()
        refresh()
    }

    func show(from mirror: NSRunningApplication) {
        self.mirror = mirror
        window.makeKeyAndOrderFront(nil)
        if #available(macOS 14.0, *) {
            NSRunningApplication.current.activate(from: mirror, options: [])
        } else {
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    func windowDidBecomeKey(_ notification: Notification) { window.level = .floating }
    func windowDidResignKey(_ notification: Notification) { window.level = .normal }

    private func refresh() {
        undoButton.isEnabled = !copying && !canvas.markup.edits.isEmpty
        copyButton.isEnabled = !copying
        tools.isEnabled = !copying
        inkButton.isEnabled = !copying && canvas.tool != .crop
        canvas.acceptsEdits = !copying
        if copying { hint.stringValue = L10n.tr("正在复制截图…"); return }
        switch canvas.tool {
        case .crop: hint.stringValue = L10n.tr("拖出要复制的区域，重新拖动可更换选区。")
        case .rectangle: hint.stringValue = L10n.tr("拖动画框，或直接按回车复制。")
        case .arrow: hint.stringValue = L10n.tr("从起点拖向要指出的位置。")
        case .text: hint.stringValue = L10n.tr("点画面输入文字，按回车完成批注。")
        }
    }

    @objc private func changeTool() {
        guard !copying, let tool = ScreenshotTool(rawValue: tools.selectedSegment) else { return }
        canvas.select(tool)
        refresh()
    }

    @objc private func changeInk() {
        guard let color = inkButton.selectedItem?.representedObject as? NSColor else { return }
        canvas.finishText()
        canvas.ink = color
        window.makeFirstResponder(canvas)
    }

    @objc private func undo() { if !copying { canvas.undoEdit() } }
    @objc private func closeEditor() { window.close() }

    @objc private func confirm() {
        guard !closed, !copying else { return }
        canvas.finishText()
        copying = true
        refresh()
        let snapshot = canvas.markup
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let png = snapshot.renderedPNG()
            DispatchQueue.main.async { [weak self] in
                guard let self, !self.closed else { return }
                guard let png, ScreenshotMarkup.copy(png, to: .general) else {
                    self.copying = false
                    self.refresh()
                    self.hint.stringValue = L10n.tr("无法复制截图，请重试。")
                    return
                }
                self.copied = true
                self.window.close()
            }
        }
    }

    func windowWillClose(_ notification: Notification) {
        closed = true
        let returnFocus = NSApp.isActive && (window.isKeyWindow || NSApp.keyWindow == nil)
        completion(copied)
        guard returnFocus, let mirror, !mirror.isTerminated else { return }
        if #available(macOS 14.0, *) {
            NSApp.yieldActivation(to: mirror)
            mirror.activate(from: .current, options: [])
        } else {
            mirror.activate(options: [.activateIgnoringOtherApps])
        }
    }
}
