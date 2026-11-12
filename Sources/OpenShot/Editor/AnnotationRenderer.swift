import AppKit

/// Draws annotations into the current NSGraphicsContext (flipped, image pixel coordinates).
enum AnnotationRenderer {
    static func textAttributes(_ a: Annotation) -> [NSAttributedString.Key: Any] {
        let shadow = NSShadow()
        shadow.shadowColor = NSColor.black.withAlphaComponent(0.45)
        shadow.shadowBlurRadius = a.fontSize * 0.12
        shadow.shadowOffset = NSSize(width: 0, height: -a.fontSize * 0.04)
        return [
            .font: NSFont.systemFont(ofSize: a.fontSize, weight: .bold),
            .foregroundColor: a.color,
            .shadow: shadow,
        ]
    }

    static func textSize(_ a: Annotation) -> CGSize {
        let s = (a.text as NSString).size(withAttributes: textAttributes(a))
        return CGSize(width: ceil(s.width), height: ceil(s.height))
    }

    private static func withShapeShadow(_ a: Annotation, _ body: () -> Void) {
        NSGraphicsContext.saveGraphicsState()
        let shadow = NSShadow()
        shadow.shadowColor = NSColor.black.withAlphaComponent(0.3)
        shadow.shadowBlurRadius = max(2, a.width * 0.8)
        shadow.shadowOffset = NSSize(width: 0, height: -max(1, a.width * 0.25))
        shadow.set()
        body()
        NSGraphicsContext.restoreGraphicsState()
    }

    static func draw(_ a: Annotation, base: CGImage, effects: EffectCache, scale: CGFloat) {
        switch a.kind {
        case .rect:
            withShapeShadow(a) {
                let p = NSBezierPath(roundedRect: a.rect, xRadius: a.width * 0.8, yRadius: a.width * 0.8)
                p.lineWidth = a.width
                a.color.setStroke()
                p.stroke()
            }
        case .filledRect:
            withShapeShadow(a) {
                a.color.setFill()
                NSBezierPath(roundedRect: a.rect, xRadius: a.width * 0.8, yRadius: a.width * 0.8).fill()
            }
        case .ellipse:
            withShapeShadow(a) {
                let p = NSBezierPath(ovalIn: a.rect)
                p.lineWidth = a.width
                a.color.setStroke()
                p.stroke()
            }
        case .line:
            withShapeShadow(a) {
                let p = NSBezierPath()
                p.move(to: a.start)
                p.line(to: a.end)
                p.lineWidth = a.width
                p.lineCapStyle = .round
                a.color.setStroke()
                p.stroke()
            }
        case .arrow:
            withShapeShadow(a) { drawArrow(a) }
        case .pen:
            let p = smoothPath(a.points)
            p.lineWidth = a.width
            p.lineCapStyle = .round
            p.lineJoinStyle = .round
            a.color.setStroke()
            p.stroke()
        case .highlighter:
            let p = smoothPath(a.points)
            p.lineWidth = a.width * 4
            p.lineCapStyle = .round
            p.lineJoinStyle = .round
            a.color.withAlphaComponent(0.35).setStroke()
            p.stroke()
        case .text:
            (a.text as NSString).draw(at: a.start, withAttributes: textAttributes(a))
        case .counter:
            let r = a.counterRadius
            let circle = CGRect(x: a.start.x - r, y: a.start.y - r, width: 2 * r, height: 2 * r)
            withShapeShadow(a) {
                a.color.setFill()
                NSBezierPath(ovalIn: circle).fill()
            }
            let attrs: [NSAttributedString.Key: Any] = [
                .font: NSFont.systemFont(ofSize: r * 1.1, weight: .heavy),
                .foregroundColor: NSColor.white,
            ]
            let s = "\(a.number)" as NSString
            let size = s.size(withAttributes: attrs)
            s.draw(at: CGPoint(x: a.start.x - size.width / 2, y: a.start.y - size.height / 2), withAttributes: attrs)
        case .blur, .pixelate:
            guard let patch = effects.image(for: a, base: base, scale: scale) else { return }
            let (img, r) = patch
            NSImage(cgImage: img, size: r.size)
                .draw(in: r, from: .zero, operation: .copy, fraction: 1, respectFlipped: true, hints: nil)
        }
    }

    private static func drawArrow(_ a: Annotation) {
        let s = a.start, e = a.end
        let dx = e.x - s.x, dy = e.y - s.y
        let len = hypot(dx, dy)
        guard len > 1 else { return }
        let ux = dx / len, uy = dy / len
        let headLen = min(max(a.width * 4.5, 12), len * 0.7)
        let headHalf = headLen * 0.5
        let baseP = CGPoint(x: e.x - ux * headLen, y: e.y - uy * headLen)
        let perp = CGPoint(x: -uy, y: ux)

        let shaft = NSBezierPath()
        shaft.move(to: s)
        shaft.line(to: CGPoint(x: baseP.x + ux * headLen * 0.3, y: baseP.y + uy * headLen * 0.3))
        shaft.lineWidth = a.width
        shaft.lineCapStyle = .round
        a.color.setStroke()
        shaft.stroke()

        let head = NSBezierPath()
        head.move(to: e)
        head.line(to: CGPoint(x: baseP.x + perp.x * headHalf, y: baseP.y + perp.y * headHalf))
        head.line(to: CGPoint(x: baseP.x - perp.x * headHalf, y: baseP.y - perp.y * headHalf))
        head.close()
        head.lineJoinStyle = .round
        head.lineWidth = max(1, a.width * 0.3)
        a.color.setFill()
        a.color.setStroke()
        head.fill()
        head.stroke()
    }

    /// Quadratic smoothing through midpoints for freehand strokes.
    private static func smoothPath(_ pts: [CGPoint]) -> NSBezierPath {
        let p = NSBezierPath()
        guard let first = pts.first else { return p }
        p.move(to: first)
        guard pts.count > 2 else {
            pts.dropFirst().forEach { p.line(to: $0) }
            return p
        }
        for i in 1..<(pts.count - 1) {
            let mid = CGPoint(x: (pts[i].x + pts[i + 1].x) / 2, y: (pts[i].y + pts[i + 1].y) / 2)
            p.curve(to: mid, controlPoint: pts[i])
        }
        p.line(to: pts[pts.count - 1])
        return p
    }
}
