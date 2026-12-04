import AppKit
import ImageIO

@MainActor
func checkScreenshotMarkup() {
    let size = CGRect(x: 0, y: 0, width: 320, height: 480)
    let space = CGColorSpace(name: CGColorSpace.sRGB)!
    let image = CGContext(data: nil, width: 320, height: 480, bitsPerComponent: 8, bytesPerRow: 0,
                          space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    image.setFillColor(CGColor(srgbRed: 0, green: 0, blue: 1, alpha: 1))
    image.fill(size)
    image.setFillColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1))
    image.fill(CGRect(x: 0, y: 240, width: 320, height: 240))
    let original = NSBitmapImageRep(cgImage: image.makeImage()!).representation(using: .png, properties: [:])!
    var markup = ScreenshotMarkup(png: original)!
    precondition(markup.renderedPNG() == original, "unmarked full frame must preserve original PNG bytes")

    func pixels(_ data: Data) -> (Int, Int, [UInt8]) {
        let cg = ScreenshotMarkup(png: data)!.image
        let stride = cg.width * 4
        let ctx = CGContext(data: nil, width: cg.width, height: cg.height, bitsPerComponent: 8, bytesPerRow: stride,
                            space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: cg.width, height: cg.height))
        return (cg.width, cg.height, Array(UnsafeBufferPointer(start: ctx.data!.assumingMemoryBound(to: UInt8.self),
                                                               count: stride * cg.height)))
    }
    let crop = CGRect(x: 40, y: 270, width: 160, height: 120)
    markup.edits = [.crop(crop)]
    let (w, h, plain) = pixels(markup.renderedPNG()!)
    precondition(w == 160 && h == 120 && plain.prefix(4).allSatisfy { $0 == 255 },
                 "asymmetric crop keeps the correct original rows and scale")
    let marks: [(ScreenshotEdit, CGRect)] = [
        (.rectangle(CGRect(x: 60, y: 320, width: 30, height: 25), .red), CGRect(x: 56, y: 316, width: 38, height: 33)),
        (.arrow(CGPoint(x: 100, y: 290), CGPoint(x: 140, y: 325), .red), CGRect(x: 95, y: 285, width: 50, height: 46)),
        (.text(CGPoint(x: 50, y: 380), "中文 QA", .red), CGRect(x: 49, y: 352, width: 100, height: 30))
    ]
    for (mark, expected) in marks {
        markup.edits = [mark, .crop(crop)]
        let (_, _, marked) = pixels(markup.renderedPNG()!)
        var colored = 0
        for row in 0..<h {
            for col in 0..<w {
                let index = (row * w + col) * 4
                if marked[index] > 160 && marked[index + 1] < 110 && marked[index + 2] < 110 {
                    let point = CGPoint(x: crop.minX + CGFloat(col) + 0.5, y: crop.maxY - CGFloat(row) - 0.5)
                    precondition(expected.contains(point), "mark must keep its original image coordinates after crop")
                    colored += 1
                }
            }
        }
        precondition(colored > 12, "each mark must be visible in the copied image")
    }
    markup.edits = [.crop(crop), .crop(CGRect(x: 10, y: 10, width: 20, height: 40))]
    markup.edits.removeLast()
    precondition(markup.selection == crop, "undo restores the previous selection")
    let pasteboard = NSPasteboard.withUniqueName()
    defer { pasteboard.releaseGlobally() }
    let result = markup.renderedPNG()!
    precondition(ScreenshotMarkup.copy(result, to: pasteboard))
    precondition(pasteboard.data(forType: .png) == result && pasteboard.data(forType: .fileURL) == nil)
    let tiff = NSBitmapImageRep(data: pasteboard.data(forType: .tiff)!)
    precondition(tiff?.pixelsWide == w && tiff?.pixelsHigh == h, "TIFF-only clients receive the same selected pixels")
    precondition(NSImage(pasteboard: pasteboard) != nil, "native apps must be able to paste the result as an image")
    print("PASS: full-resolution PNG, crop orientation, rectangle, arrow, Chinese text, undo and native image paste")
}
