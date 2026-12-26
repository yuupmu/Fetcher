import AppKit
let out = CommandLine.arguments[1]; try? FileManager.default.createDirectory(atPath: out, withIntermediateDirectories: true)
for (n, s) in [("16x16", 16), ("16x16@2x", 32), ("32x32", 32), ("32x32@2x", 64), ("128x128", 128), ("128x128@2x", 256), ("256x256", 256), ("256x256@2x", 512), ("512x512", 512), ("512x512@2x", 1024)] {
    let r = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: s, pixelsHigh: s, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: r)
    let k = CGFloat(s) / 1024, box = NSBezierPath(roundedRect: NSRect(x: 100 * k, y: 100 * k, width: 824 * k, height: 824 * k), xRadius: 186 * k, yRadius: 186 * k)
    NSGradient(starting: NSColor(srgbRed: 0.13, green: 0.13, blue: 0.16, alpha: 1), ending: NSColor(srgbRed: 0.04, green: 0.04, blue: 0.05, alpha: 1))!.draw(in: box, angle: -90)
    for (i, h) in [150, 330, 520, 250, 430, 300, 170].enumerated() {
        (i < 3 ? NSColor(srgbRed: 0.30, green: 0.49, blue: 1, alpha: 1) : .white).setFill()
        NSBezierPath(roundedRect: NSRect(x: (232 + CGFloat(i) * 84) * k, y: (512 - CGFloat(h) / 2) * k, width: 52 * k, height: CGFloat(h) * k), xRadius: 26 * k, yRadius: 26 * k).fill()
    }
    NSGraphicsContext.restoreGraphicsState(); try! r.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(out)/icon_\(n).png"))
}
