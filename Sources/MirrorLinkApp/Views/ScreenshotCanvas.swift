import AppKit

@MainActor
final class ScreenshotCanvas: NSView, NSTextFieldDelegate {
    private(set) var markup: ScreenshotMarkup
    private(set) var tool: ScreenshotTool = .rectangle
    var ink = NSColor(srgbRed: 1, green: 0.29, blue: 0.23, alpha: 1)
    var onChange: (() -> Void)?
    var acceptsEdits = true
    private var dragStart: CGPoint?
    private var dragPoint: CGPoint?
    private var entry: NSTextField?
    private var entryOrigin: CGPoint = .zero

    init(markup: ScreenshotMarkup) {
        self.markup = markup
        super.init(frame: .zero)
        setAccessibilityElement(true)
        setAccessibilityRole(.group)
        updateLanguage()
    }

    func updateLanguage() {
        setAccessibilityLabel(L10n.tr("截图标注画布"))
        entry?.placeholderString = L10n.tr("输入批注")
        entry?.setAccessibilityLabel(L10n.tr("文字批注"))
    }

    required init?(coder: NSCoder) { nil }
    override var acceptsFirstResponder: Bool { true }
    override var isOpaque: Bool { true }

    private var scale: CGFloat {
        max(0.001, min(max(1, bounds.width - 24) / markup.bounds.width,
                       max(1, bounds.height - 16) / markup.bounds.height))
    }

    private var imageRect: CGRect {
        let size = CGSize(width: markup.bounds.width * scale, height: markup.bounds.height * scale)
        return CGRect(x: (bounds.width - size.width) / 2, y: (bounds.height - size.height) / 2,
                      width: size.width, height: size.height)
    }

    private func imagePoint(_ p: CGPoint) -> CGPoint {
        CGPoint(x: min(max(0, (p.x - imageRect.minX) / scale), markup.bounds.width),
                y: min(max(0, (p.y - imageRect.minY) / scale), markup.bounds.height))
    }

    private func viewRect(_ rect: CGRect) -> CGRect {
        CGRect(x: imageRect.minX + rect.minX * scale, y: imageRect.minY + rect.minY * scale,
               width: rect.width * scale, height: rect.height * scale)
    }

    override func resetCursorRects() {
        super.resetCursorRects()
        addCursorRect(imageRect, cursor: tool == .text ? .iBeam : .crosshair)
    }

    override func layout() {
        super.layout()
        layoutTextEntry()
        needsDisplay = true
    }

    private var draft: ScreenshotEdit? {
        guard let start = dragStart, let end = dragPoint else { return nil }
        let rect = CGRect(x: min(start.x, end.x), y: min(start.y, end.y),
                          width: abs(end.x - start.x), height: abs(end.y - start.y))
        switch tool {
        case .crop: return .crop(rect.integral.intersection(markup.bounds))
        case .rectangle: return .rectangle(rect, ink)
        case .arrow: return .arrow(start, end, ink)
        case .text: return nil
        }
    }

    override func draw(_ dirtyRect: NSRect) {
        NSColor(white: 0.105, alpha: 1).setFill()
        dirtyRect.fill()
        guard let context = NSGraphicsContext.current?.cgContext else { return }
        context.saveGState()
        context.translateBy(x: imageRect.minX, y: imageRect.minY)
        context.scaleBy(x: scale, y: scale)
        context.clip(to: markup.bounds)
        context.interpolationQuality = .high
        context.draw(markup.image, in: markup.bounds)
        for edit in markup.edits { markup.draw(edit) }
        if let draft { markup.draw(draft) }
        context.restoreGState()

        let selection: CGRect
        if case let .crop(rect) = draft { selection = rect } else { selection = markup.selection }
        if selection != markup.bounds && !selection.isEmpty {
            let rect = viewRect(selection)
            let shade = NSBezierPath(rect: imageRect)
            shade.appendRect(rect)
            shade.windingRule = .evenOdd
            NSColor.black.withAlphaComponent(0.6).setFill()
            shade.fill()
            let border = NSBezierPath(rect: rect)
            NSColor.white.setStroke()
            border.lineWidth = 1
            border.stroke()
        }
    }

    override func mouseDown(with event: NSEvent) {
        guard acceptsEdits else { return }
        finishText()
        window?.makeFirstResponder(self)
        let p = convert(event.locationInWindow, from: nil)
        guard imageRect.contains(p) else { return }
        if tool == .text {
            beginText(at: imagePoint(p))
        } else {
            dragStart = imagePoint(p)
            dragPoint = dragStart
        }
        needsDisplay = true
    }

    override func mouseDragged(with event: NSEvent) {
        guard acceptsEdits, dragStart != nil else { return }
        dragPoint = imagePoint(convert(event.locationInWindow, from: nil))
        needsDisplay = true
    }

    override func mouseUp(with event: NSEvent) {
        guard acceptsEdits, let start = dragStart else { return }
        let end = imagePoint(convert(event.locationInWindow, from: nil))
        dragPoint = end
        let dx = abs(end.x - start.x) * scale, dy = abs(end.y - start.y) * scale
        let significant = tool == .arrow ? hypot(dx, dy) >= 3 : min(dx, dy) >= 3
        if significant, let draft { markup.edits.append(draft) }
        dragStart = nil
        dragPoint = nil
        needsDisplay = true
        onChange?()
    }

    func select(_ newTool: ScreenshotTool) {
        finishText()
        tool = newTool
        dragStart = nil
        dragPoint = nil
        window?.invalidateCursorRects(for: self)
        window?.makeFirstResponder(self)
        needsDisplay = true
    }

    func undoEdit() {
        finishText()
        guard !markup.edits.isEmpty else { return }
        markup.edits.removeLast()
        needsDisplay = true
        onChange?()
    }

    private func beginText(at point: CGPoint) {
        entryOrigin = markup.textAnchor(point)
        let field = NSTextField()
        field.placeholderString = L10n.tr("输入批注")
        field.setAccessibilityLabel(L10n.tr("文字批注"))
        field.isBezeled = true
        field.bezelStyle = .roundedBezel
        field.usesSingleLineMode = true
        field.lineBreakMode = .byClipping
        field.delegate = self
        entry = field
        addSubview(field)
        layoutTextEntry()
        window?.makeFirstResponder(field)
    }

    private func layoutTextEntry() {
        guard let field = entry else { return }
        let x = imageRect.minX + entryOrigin.x * scale
        let top = imageRect.minY + entryOrigin.y * scale
        field.font = .systemFont(ofSize: max(12, markup.font.pointSize * scale), weight: .semibold)
        let width = min(imageRect.width, max(110, imageRect.maxX - x))
        let height = field.fittingSize.height
        field.frame = CGRect(x: min(x, imageRect.maxX - width), y: max(imageRect.minY, top - height),
                             width: width, height: height)
    }

    func finishText(commit: Bool = true) {
        guard let field = entry else { return }
        entry = nil
        field.delegate = nil
        let value = (field.currentEditor()?.string ?? field.stringValue).trimmingCharacters(in: .whitespacesAndNewlines)
        if commit, !value.isEmpty { markup.edits.append(.text(entryOrigin, value, ink)) }
        window?.makeFirstResponder(self)
        field.removeFromSuperview()
        needsDisplay = true
        onChange?()
    }

    func controlTextDidEndEditing(_ obj: Notification) { finishText() }

    func control(_ control: NSControl, textView: NSTextView, doCommandBy selector: Selector) -> Bool {
        if selector == #selector(NSResponder.cancelOperation(_:)) { finishText(commit: false); return true }
        if selector == #selector(NSResponder.insertNewline(_:)) { finishText(); return true }
        return false
    }
}
