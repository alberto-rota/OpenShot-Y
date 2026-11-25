import AppKit

/// Monochrome aperture glyph for the menu bar, matching the app icon's six-blade iris.
/// Drawn as a template image so macOS tints it for light, dark and highlighted menu bars.
enum ApertureGlyph {
    static func image(size: CGFloat = 18) -> NSImage {
        let img = NSImage(size: NSSize(width: size, height: size), flipped: false) { rect in
            let c = CGPoint(x: rect.midX, y: rect.midY)
            let line = size / 12                 // 1.5 pt at 18 pt
            let outer = size / 2 - line / 2 - 0.5
            let inner = outer * 0.36             // open hexagon in the middle

            NSColor.black.setStroke()
            let ring = NSBezierPath(ovalIn: CGRect(x: c.x - outer, y: c.y - outer, width: outer * 2, height: outer * 2))
            ring.lineWidth = line
            ring.stroke()

            // Hexagon vertices; each blade edge runs along one hexagon side and on to the ring.
            let v: [CGPoint] = (0..<6).map { i in
                let a = CGFloat(i) * .pi / 3 + .pi / 6
                return CGPoint(x: c.x + inner * cos(a), y: c.y + inner * sin(a))
            }
            let blades = NSBezierPath()
            blades.lineWidth = line * 0.8
            blades.lineCapStyle = .round
            for i in 0..<6 {
                let a = v[i], b = v[(i + 1) % 6]
                let d = CGPoint(x: b.x - a.x, y: b.y - a.y)
                // Extend from a through b until the ray meets the ring: solve |a + t·d - c| = outer.
                let fx = a.x - c.x, fy = a.y - c.y
                let qa = d.x * d.x + d.y * d.y
                let qb = 2 * (fx * d.x + fy * d.y)
                let qc = fx * fx + fy * fy - outer * outer
                let t = (-qb + sqrt(qb * qb - 4 * qa * qc)) / (2 * qa)
                blades.move(to: a)
                blades.line(to: CGPoint(x: a.x + t * d.x, y: a.y + t * d.y))
            }
            blades.stroke()
            return true
        }
        img.isTemplate = true
        img.accessibilityDescription = "OpenShot-Y"
        return img
    }
}
