// Draws the DMG window background with AppKit: "drag OpenShot to Applications" on top, and below it
// how to allow it to open the first time (System Settings, or the Terminal steps on the Install page).
//   swift scripts/dmg-background.swift out.png <scale>      scale 1 → 800×685, 2 → 1600×1370
// release.sh renders both scales and merges them into one HiDPI TIFF.
// Keep W/H and the icon centres in sync with the Finder layout in release.sh.
import AppKit

let W: CGFloat = 800, H: CGFloat = 685
let appCenter = CGPoint(x: 250, y: 150)   // top-left origin, like Finder's icon positions
let appsCenter = CGPoint(x: 550, y: 150)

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
/// A rect given in top-left coordinates.
func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> NSRect { NSRect(x: x, y: H - y - h, width: w, height: h) }

NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

// Paper with a faint vertical wash.
NSGradient(starting: paper, ending: paper2)!.draw(in: NSRect(x: 0, y: 0, width: W, height: H), angle: -90)

// ---------- fonts and text ----------
func serif(_ size: CGFloat) -> NSFont {
    NSFont(name: "IowanOldStyle-Roman", size: size) ?? NSFont(name: "Palatino-Roman", size: size) ?? .systemFont(ofSize: size)
}
let sans = NSFont.systemFont(ofSize: 11.5), sansBold = NSFont.systemFont(ofSize: 11.5, weight: .semibold)
let mono = NSFont.monospacedSystemFont(ofSize: 10.5, weight: .regular)
let label = NSFont.monospacedSystemFont(ofSize: 10, weight: .medium)

func centered(_ s: String, font: NSFont, color: NSColor, centerY: CGFloat, kern: CGFloat = 0) {
    let str = NSAttributedString(string: s, attributes: [.font: font, .foregroundColor: color, .kern: kern])
    let size = str.size()
    str.draw(at: CGPoint(x: (W - size.width) / 2, y: H - centerY - size.height / 2))
}

/// Inline markup: **bold**, `mono`. Everything else in the body font.
func rich(_ s: String, color: NSColor = ink2, font: NSFont = sans) -> NSMutableAttributedString {
    let out = NSMutableAttributedString()
    var bold = false, code = false, run = ""
    func flush() {
        guard !run.isEmpty else { return }
        let f = code ? mono : bold ? sansBold : font
        out.append(NSAttributedString(string: run, attributes: [.font: f, .foregroundColor: bold || code ? ink : color]))
        run = ""
    }
    var chars = Array(s)[...]
    while let c = chars.first {
        if c == "*", chars.dropFirst().first == "*" { flush(); bold.toggle(); chars = chars.dropFirst(2); continue }
        if c == "`" { flush(); code.toggle(); chars = chars.dropFirst(); continue }
        run.append(c); chars = chars.dropFirst()
    }
    flush()
    let para = NSMutableParagraphStyle()
    para.lineSpacing = 2.5
    out.addAttribute(.paragraphStyle, value: para, range: NSRange(location: 0, length: out.length))
    return out
}

/// Draws wrapped text at (x, y) top-left, `w` wide; returns the y just below it.
@discardableResult
func text(_ str: NSAttributedString, x: CGFloat, y: CGFloat, w: CGFloat) -> CGFloat {
    let h = ceil(str.boundingRect(with: NSSize(width: w, height: 1000), options: [.usesLineFragmentOrigin, .usesFontLeading]).height) + 3
    str.draw(with: box(x, y, w, h), options: [.usesLineFragmentOrigin, .usesFontLeading])
    return y + h - 3
}

/// A numbered step: red number in a circle, then the wrapped text.
@discardableResult
func step(_ n: String, _ s: String, x: CGFloat, y: CGFloat, w: CGFloat) -> CGFloat {
    let r = box(x, y + 0.5, 16, 16)
    red.setFill()
    NSBezierPath(ovalIn: r).fill()
    let num = NSAttributedString(string: n, attributes: [.font: NSFont.systemFont(ofSize: 9.5, weight: .bold), .foregroundColor: NSColor.white])
    let ns = num.size()
    num.draw(at: CGPoint(x: r.midX - ns.width / 2, y: r.midY - ns.height / 2))
    return text(rich(s), x: x + 24, y: y, w: w - 24) + 9
}

// ---------- 1. drag to Applications ----------
centered("Drag OpenShot Y into Applications", font: serif(22), color: ink, centerY: 38)

// Soft "wells" under both icons so the drop target reads as a place.
for c in [appCenter, appsCenter] {
    hex(0x171615, 0.045).setFill()
    NSBezierPath(roundedRect: box(c.x - 82, c.y - 78, 164, 164), xRadius: 34, yRadius: 34).fill()
}

// Curved dashed arrow from the app to Applications.
let c1 = p(appCenter.x + 140, appCenter.y - 58), c2 = p(appsCenter.x - 144, appsCenter.y - 58)
let start = p(appCenter.x + 92, appCenter.y - 6), end = p(appsCenter.x - 96, appsCenter.y - 6)
let arrow = NSBezierPath()
arrow.move(to: start)
arrow.curve(to: end, controlPoint1: c1, controlPoint2: c2)
arrow.lineWidth = 3.5
arrow.lineCapStyle = .round
arrow.setLineDash([9, 8], count: 2, phase: 0)
red.setStroke()
arrow.stroke()

// Arrowhead, aimed along the curve's final tangent.
let tangent = atan2(end.y - c2.y, end.x - c2.x)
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

// ---------- divider ----------
let top: CGFloat = 262
hex(0x171615, 0.12).setFill()
NSRect(x: 40, y: H - top, width: W - 80, height: 1).fill()

// ---------- 2. allow it to open ----------
centered("THEN, THE FIRST TIME YOU OPEN IT", font: label, color: red, centerY: top + 30, kern: 1.2)
centered("Allow it to open", font: serif(20), color: ink, centerY: top + 56)
let intro = rich("It isn’t notarized by Apple yet, so macOS blocks it once. Open it, click **Done**, then either:")
let introPara = NSMutableParagraphStyle(); introPara.alignment = .center; introPara.lineSpacing = 2.5
intro.addAttribute(.paragraphStyle, value: introPara, range: NSRange(location: 0, length: intro.length))
text(intro, x: 90, y: top + 76, w: W - 180)

// One column: System Settings first, then the Terminal route on the Install page.
let colW: CGFloat = 600, lx = (W - colW) / 2
func colTitle(_ s: String, y: CGFloat) -> CGFloat {
    NSAttributedString(string: s, attributes: [.font: NSFont.systemFont(ofSize: 12.5, weight: .semibold), .foregroundColor: ink])
        .draw(at: CGPoint(x: lx, y: H - y - 15))
    return y + 26
}
var y = colTitle("In System Settings", y: top + 108)
y = step("1", "Open **System Settings › Privacy & Security**.", x: lx, y: y, w: colW)
y = step("2", "Scroll down to **Security**, click **Open Anyway** and confirm.", x: lx, y: y, w: colW) + 2

// What that row looks like (site/media/systemsettings.png, 2×), with the button ringed in orange.
let shotPath = "site/media/systemsettings.png"   // release.sh runs this from the repo root
guard let shot = NSImage(contentsOfFile: shotPath), let shotRep = shot.representations.first else { fatalError("missing \(shotPath)") }
let shotPx = CGSize(width: shotRep.pixelsWide, height: shotRep.pixelsHigh)
let shotW = colW - 24, shotH = (shotW * shotPx.height / shotPx.width).rounded()
let shotRect = box(lx + 24, y, shotW, shotH)
NSGraphicsContext.saveGraphicsState()
let shadow = NSShadow(); shadow.shadowColor = hex(0x171615, 0.25); shadow.shadowBlurRadius = 10; shadow.shadowOffset = NSSize(width: 0, height: -3)
shadow.set()
hex(0x1E1E20).setFill()
NSBezierPath(roundedRect: shotRect, xRadius: 9, yRadius: 9).fill()
NSGraphicsContext.restoreGraphicsState()
NSGraphicsContext.saveGraphicsState()
NSBezierPath(roundedRect: shotRect, xRadius: 9, yRadius: 9).addClip()
shot.draw(in: shotRect, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: [.interpolation: NSImageInterpolation.high])
NSGraphicsContext.restoreGraphicsState()
// "Open Anyway" sits at about x 714–928, y 18–66 of the 958×198 screenshot.
let k = shotW / shotPx.width
let btn = box(lx + 24 + 714 * k - 4, y + 18 * k - 4, (928 - 714) * k + 8, (66 - 18) * k + 8)
let ringPath = NSBezierPath(roundedRect: btn, xRadius: 9, yRadius: 9)
ringPath.lineWidth = 2.5
red.setStroke()
ringPath.stroke()
y += shotH + 18
y = colTitle("Or in Terminal", y: y)
y = text(rich("If there’s no **Open Anyway** button, or macOS says the app is damaged, follow the steps at:"), x: lx, y: y, w: colW) + 6
NSAttributedString(string: "albertorota.dev/openshot/install", attributes: [.font: NSFont.monospacedSystemFont(ofSize: 13, weight: .semibold), .foregroundColor: red])
    .draw(at: CGPoint(x: lx, y: H - y - 16))

NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: args[1]))
