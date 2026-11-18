// Draws the DMG window background (the "drag OpenShot to Applications" art) with AppKit.
//   swift scripts/dmg-background.swift out.png <scale>      scale 1 → 640×400, 2 → 1280×800
// release.sh renders both scales and merges them into one HiDPI TIFF.
// Keep W/H and the icon centres in sync with the Finder layout in release.sh.
import AppKit

let W: CGFloat = 640, H: CGFloat = 400
let appCenter = CGPoint(x: 170, y: 190)   // top-left origin, like Finder's icon positions
let appsCenter = CGPoint(x: 470, y: 190)

let args = CommandLine.arguments
let scale = CGFloat(Double(args.count > 2 ? args[2] : "1") ?? 1)
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(W * scale), pixelsHigh: Int(H * scale),
                           bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                           colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
rep.size = NSSize(width: W, height: H)   // points, so the TIFF carries the right DPI

func hex(_ v: UInt32, _ a: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat((v >> 16) & 0xFF) / 255, green: CGFloat((v >> 8) & 0xFF) / 255, blue: CGFloat(v & 0xFF) / 255, alpha: a)
}
let paper = hex(0xF2EFE8), paper2 = hex(0xE9E5DC), ink = hex(0x171615), ink2 = hex(0x5D5A54), red = hex(0xD8361C)

/// Flip from top-left (Finder) coordinates to AppKit's bottom-left.
func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: H - y) }

NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

// Paper with a faint vertical wash.
NSGradient(starting: paper, ending: paper2)!.draw(in: NSRect(x: 0, y: 0, width: W, height: H), angle: -90)

// Soft "wells" under both icons so the drop target reads as a place.
for c in [appCenter, appsCenter] {
    let r = NSRect(x: c.x - 82, y: H - c.y - 82, width: 164, height: 164)
    hex(0x171615, 0.045).setFill()
    NSBezierPath(roundedRect: r, xRadius: 34, yRadius: 34).fill()
}

// Curved dashed arrow from the app to Applications.
let start = p(appCenter.x + 92, appCenter.y - 6), end = p(appsCenter.x - 96, appsCenter.y - 6)
let arrow = NSBezierPath()
arrow.move(to: start)
arrow.curve(to: end, controlPoint1: p(appCenter.x + 140, appCenter.y - 58), controlPoint2: p(appsCenter.x - 144, appsCenter.y - 58))
arrow.lineWidth = 3.5
arrow.lineCapStyle = .round
arrow.setLineDash([9, 8], count: 2, phase: 0)
red.setStroke()
arrow.stroke()

// Arrowhead, aimed along the curve's final tangent.
let tangent = atan2(end.y - p(appsCenter.x - 144, appsCenter.y - 58).y, end.x - p(appsCenter.x - 144, appsCenter.y - 58).x)
let head = NSBezierPath()
for (i, da) in [CGFloat.pi * 0.82, 0, -CGFloat.pi * 0.82].enumerated() {
    let len: CGFloat = i == 1 ? 0 : 15
    let pt = CGPoint(x: end.x + cos(tangent + da) * len, y: end.y + sin(tangent + da) * len)
    i == 0 ? head.move(to: pt) : head.line(to: pt)
}
head.lineWidth = 3.5
head.lineCapStyle = .round
head.lineJoinStyle = .round
head.stroke()

// Copy.
func serif(_ size: CGFloat, italic: Bool = false) -> NSFont {
    let base = NSFont(name: italic ? "IowanOldStyle-Italic" : "IowanOldStyle-Roman", size: size)
        ?? NSFont(name: "Palatino-Roman", size: size) ?? .systemFont(ofSize: size)
    return base
}
func draw(_ s: String, font: NSFont, color: NSColor, centerY: CGFloat, kern: CGFloat = 0) {
    let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color, .kern: kern]
    let str = NSAttributedString(string: s, attributes: attrs)
    let size = str.size()
    str.draw(at: CGPoint(x: (W - size.width) / 2, y: H - centerY - size.height / 2))
}
draw("Drag OpenShot into Applications", font: serif(22), color: ink, centerY: 318)
let mono = NSFont.monospacedSystemFont(ofSize: 11, weight: .regular)
draw("then open it from Spotlight or Launchpad", font: mono, color: ink2, centerY: 348, kern: 0.3)

NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: args[1]))
