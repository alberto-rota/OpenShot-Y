import AppKit

/// Monochrome version of the app icon for the menu bar: the rim, then six solid blades separated by
/// thin seams around the hexagonal opening, with the glint inside it. Geometry follows
/// Resources/Icon/AppIcon.svg (blade radius 300, opening radius 118, blades turning clockwise).
/// Drawn as a template image so macOS tints it for light, dark and highlighted menu bars.
enum ApertureGlyph {
    static func image(size: CGFloat = 18) -> NSImage {
        let img = NSImage(size: NSSize(width: size, height: size), flipped: false) { rect in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            let u = size / 18                     // tuned at 18 pt; scales for other sizes
            let c = CGPoint(x: rect.midX, y: rect.midY)
            let ringW = 1.15 * u
            let ringR = size / 2 - 0.25 * u - ringW / 2
            let bladeR = ringR - ringW / 2 - 0.9 * u
            let hexR = bladeR * 118 / 300
            let seam = 0.85 * u

            ctx.setFillColor(NSColor.black.cgColor)
            ctx.setStrokeColor(NSColor.black.cgColor)

            // Rim
            ctx.setLineWidth(ringW)
            ctx.strokeEllipse(in: CGRect(x: c.x - ringR, y: c.y - ringR, width: ringR * 2, height: ringR * 2))

            // Blades as one solid disc; seams and the opening are cut out of it.
            ctx.fillEllipse(in: CGRect(x: c.x - bladeR, y: c.y - bladeR, width: bladeR * 2, height: bladeR * 2))

            // Opening vertices, clockwise from 75° as in the icon.
            let v: [CGPoint] = (0..<6).map { i in
                let a = (75 - 60 * CGFloat(i)) * .pi / 180
                return CGPoint(x: c.x + hexR * cos(a), y: c.y + hexR * sin(a))
            }
            ctx.saveGState()
            ctx.addEllipse(in: CGRect(x: c.x - bladeR, y: c.y - bladeR, width: bladeR * 2, height: bladeR * 2))
            ctx.clip()                            // cuts stay inside the blades, off the rim
            ctx.setBlendMode(.clear)
            let hex = CGMutablePath()
            hex.addLines(between: v)
            hex.closeSubpath()
            ctx.addPath(hex)
            ctx.fillPath()

            // Each seam runs along one side of the opening and on past the blade edge.
            ctx.setLineWidth(seam)
            ctx.setLineCap(.butt)
            for i in 0..<6 {
                let a = v[i], b = v[(i + 1) % 6]
                let dx = b.x - a.x, dy = b.y - a.y
                let reach = bladeR * 2 / hypot(dx, dy)   // comfortably beyond the disc edge
                ctx.move(to: a)
                ctx.addLine(to: CGPoint(x: a.x + dx * reach, y: a.y + dy * reach))
            }
            ctx.strokePath()
            ctx.restoreGState()

            // Glint, up and to the left of centre.
            let g = CGPoint(x: c.x - bladeR * 0.113, y: c.y + bladeR * 0.127)
            let gr = 0.75 * u
            ctx.fillEllipse(in: CGRect(x: g.x - gr, y: g.y - gr, width: gr * 2, height: gr * 2))
            return true
        }
        img.isTemplate = true
        img.accessibilityDescription = "OpenShot-Y"
        return img
    }
}
