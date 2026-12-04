import AppKit
import ImageIO
import UniformTypeIdentifiers

enum ScreenshotTool: Int, CaseIterable {
    case crop, rectangle, arrow, text

    var label: String {
        switch self {
        case .crop: return L10n.tr("裁剪")
        case .rectangle: return L10n.tr("矩形框")
        case .arrow: return L10n.tr("箭头")
        case .text: return L10n.tr("文字批注")
        }
    }

    var symbol: String {
        switch self {
        case .crop: return "crop"
        case .rectangle: return "rectangle"
        case .arrow: return "arrow.up.right"
        case .text: return "textformat"
        }
    }
}

enum ScreenshotEdit {
    case crop(CGRect)
    case rectangle(CGRect, NSColor)
    case arrow(CGPoint, CGPoint, NSColor)
    case text(CGPoint, String, NSColor)
}

/// All edit coordinates are original image pixels, measured from the bottom left.
struct ScreenshotMarkup {
    let originalPNG: Data
    let image: CGImage
    var edits: [ScreenshotEdit] = []

    init?(png: Data) {
        guard let source = CGImageSourceCreateWithData(png as CFData, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else { return nil }
        originalPNG = png
        self.image = image
    }

    var bounds: CGRect { CGRect(x: 0, y: 0, width: image.width, height: image.height) }
    var stroke: CGFloat { max(2, min(bounds.width, bounds.height) * 0.008) }
    var font: NSFont { .systemFont(ofSize: max(12, min(bounds.width, bounds.height) * 0.043), weight: .semibold) }

    var selection: CGRect {
        for case let .crop(rect) in edits.reversed() { return rect.intersection(bounds).integral }
        return bounds
    }

    func textAnchor(_ point: CGPoint) -> CGPoint {
        CGPoint(x: min(max(point.x, 0), max(0, bounds.width - 2 * font.pointSize)),
                y: min(bounds.height, max(min(bounds.height, font.pointSize * 1.35), point.y)))
    }

    func draw(_ edit: ScreenshotEdit) {
        switch edit {
        case .crop: break
        case let .rectangle(rect, color):
            let path = NSBezierPath(rect: rect)
            path.lineJoinStyle = .round
            strokePath(path, color)
        case let .arrow(start, tip, color):
            let dx = tip.x - start.x, dy = tip.y - start.y
            let length = hypot(dx, dy)
            guard length > 0 else { return }
            let head = min(stroke * 5, length * 0.65)
            let ux = dx / length, uy = dy / length
            let neck = CGPoint(x: tip.x - head * ux, y: tip.y - head * uy)
            let shaft = NSBezierPath()
            shaft.move(to: start)
            shaft.line(to: neck)
            shaft.lineCapStyle = .round
            strokePath(shaft, color)
            let triangle = NSBezierPath()
            triangle.move(to: tip)
            triangle.line(to: CGPoint(x: neck.x - uy * head * 0.48, y: neck.y + ux * head * 0.48))
            triangle.line(to: CGPoint(x: neck.x + uy * head * 0.48, y: neck.y - ux * head * 0.48))
            triangle.close()
            triangle.lineJoinStyle = .round
            NSColor.black.withAlphaComponent(0.75).setStroke()
            triangle.lineWidth = stroke * 0.32
            triangle.stroke()
            color.setFill()
            triangle.fill()
        case let .text(point, value, color):
            let anchor = textAnchor(point)
            let paragraph = NSMutableParagraphStyle()
            paragraph.lineBreakMode = .byCharWrapping
            let text = NSAttributedString(string: value, attributes: [
                .font: font, .foregroundColor: color, .paragraphStyle: paragraph
            ])
            let padding = font.pointSize * 0.22
            let width = max(1, bounds.maxX - anchor.x - 2 * padding)
            let options: NSString.DrawingOptions = [.usesLineFragmentOrigin, .usesFontLeading]
            let measured = text.boundingRect(with: CGSize(width: width, height: .greatestFiniteMagnitude), options: options)
            let height = min(bounds.height, ceil(measured.height) + 2 * padding)
            let label = CGRect(x: anchor.x, y: max(0, anchor.y - height),
                               width: min(width, ceil(measured.width)) + 2 * padding, height: height)
            NSColor(white: 0.07, alpha: 0.94).setFill()
            NSBezierPath(roundedRect: label, xRadius: padding, yRadius: padding).fill()
            text.draw(with: label.insetBy(dx: padding, dy: padding), options: options)
        }
    }

    private func strokePath(_ path: NSBezierPath, _ color: NSColor) {
        path.lineWidth = stroke * 1.4
        NSColor.black.withAlphaComponent(0.72).setStroke()
        path.stroke()
        path.lineWidth = stroke
        color.setStroke()
        path.stroke()
    }

    func renderedPNG() -> Data? {
        guard !edits.isEmpty else { return originalPNG }
        let region = selection
        guard region.width >= 1, region.height >= 1 else { return nil }
        // CGImage cropping counts rows from the top. The canvas and CGContext draw from the bottom.
        let rows = CGRect(x: region.minX, y: bounds.height - region.maxY, width: region.width, height: region.height)
        guard let cropped = image.cropping(to: rows) else { return nil }
        let marked = edits.contains { edit in
            if case .crop = edit { return false }
            return true
        }
        if !marked && region == bounds { return originalPNG }
        let result: CGImage
        if marked {
            let space = image.colorSpace.flatMap { $0.model == .rgb ? $0 : nil } ?? CGColorSpace(name: CGColorSpace.sRGB)!
            guard let context = CGContext(data: nil, width: cropped.width, height: cropped.height,
                        bitsPerComponent: 8, bytesPerRow: 0, space: space,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
            context.draw(cropped, in: CGRect(origin: .zero, size: region.size))
            context.translateBy(x: -region.minX, y: -region.minY)
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
            for edit in edits { draw(edit) }
            NSGraphicsContext.restoreGraphicsState()
            guard let composite = context.makeImage() else { return nil }
            result = composite
        } else {
            result = cropped
        }
        let bytes = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(bytes, UTType.png.identifier as CFString, 1, nil) else { return nil }
        CGImageDestinationAddImage(destination, result, nil)
        return CGImageDestinationFinalize(destination) ? bytes as Data : nil
    }

    @MainActor
    static func copy(_ png: Data, to pasteboard: NSPasteboard) -> Bool {
        let item = NSPasteboardItem()
        guard item.setData(png, forType: .png) else { return false }
        // Keep the original PNG immediately available. Older Mac paste targets
        // can request TIFF without making every capture pay for a second encoding.
        item.setDataProvider(ScreenshotTIFFProvider.shared, forTypes: [.tiff])
        pasteboard.clearContents()
        return pasteboard.writeObjects([item])
    }
}

private final class ScreenshotTIFFProvider: NSObject, NSPasteboardItemDataProvider {
    static let shared = ScreenshotTIFFProvider()

    func pasteboard(_ pasteboard: NSPasteboard?, item: NSPasteboardItem, provideDataForType type: NSPasteboard.PasteboardType) {
        guard type == .tiff, let png = item.data(forType: .png),
              let tiff = NSBitmapImageRep(data: png)?.tiffRepresentation else { return }
        item.setData(tiff, forType: type)
    }
}
