// Draws the app icon: the dark shell pane with a prompt on the left, the light Claude pane with the waiting dot on the right.
// Usage: swift scripts/make-icon.swift <out.png> [<web folder>]
// Writes the 1024 px macOS icon to <out.png>; with a web folder also icon-180.png and icon-512.png there,
// full bleed and without shadow, because iOS rounds the corners of a home screen icon itself.
import AppKit

func color(_ rgb: UInt32) -> NSColor {
    NSColor(srgbRed: CGFloat(rgb >> 16 & 0xFF) / 255, green: CGFloat(rgb >> 8 & 0xFF) / 255,
            blue: CGFloat(rgb & 0xFF) / 255, alpha: 1)
}

/// The icon as a PNG of `size` pixels, drawn on a 1024 grid; `fullBleed` fills the square with the 824 px body.
func icon(size: Int, fullBleed: Bool) -> Data {
    let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size, bitsPerSample: 8,
                                  samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                                  bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
    let transform = NSAffineTransform()
    transform.scale(by: CGFloat(size) / (fullBleed ? 824 : 1024))
    if fullBleed { transform.translateX(by: -100, yBy: -100) }
    transform.concat()

    // The macOS icon shape: an 824 px rounded square with a soft shadow; the Claude pane is its white fill.
    let body = NSRect(x: 100, y: 100, width: 824, height: 824)
    let shape = fullBleed ? NSBezierPath(rect: body) : NSBezierPath(roundedRect: body, xRadius: 185, yRadius: 185)
    NSGraphicsContext.saveGraphicsState()
    if !fullBleed {
        let shadow = NSShadow()
        shadow.shadowColor = NSColor.black.withAlphaComponent(0.3)
        shadow.shadowOffset = NSSize(width: 0, height: -10)
        shadow.shadowBlurRadius = 20
        shadow.set()
    }
    color(0xFFFFFF).setFill()
    shape.fill()
    NSGraphicsContext.restoreGraphicsState()
    shape.addClip()

    // Shell pane with the prompt.
    color(0x101214).setFill()
    NSRect(x: 100, y: 100, width: 330, height: 824).fill()
    let prompt = NSBezierPath()
    prompt.move(to: NSPoint(x: 195, y: 617))
    prompt.line(to: NSPoint(x: 326, y: 512))
    prompt.line(to: NSPoint(x: 195, y: 407))
    prompt.lineWidth = 62
    prompt.lineCapStyle = .round
    prompt.lineJoinStyle = .round
    color(0x55CC55).setStroke()
    prompt.stroke()

    // The waiting dot in the Claude pane.
    color(0xCF222E).setFill()
    NSBezierPath(ovalIn: NSRect(x: 572, y: 407, width: 210, height: 210)).fill()

    NSGraphicsContext.current?.flushGraphics()
    NSGraphicsContext.current = nil
    return bitmap.representation(using: .png, properties: [:])!
}

let args = CommandLine.arguments
try icon(size: 1024, fullBleed: false).write(to: URL(fileURLWithPath: args[1]))
if args.count > 2 {
    for size in [180, 512] {
        try icon(size: size, fullBleed: true).write(to: URL(fileURLWithPath: args[2]).appendingPathComponent("icon-\(size).png"))
    }
}
