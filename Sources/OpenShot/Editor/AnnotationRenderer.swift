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

    // MARK: Callout

    static func calloutAttributes(_ a: Annotation) -> [NSAttributedString.Key: Any] {
        let c = a.color.usingColorSpace(.sRGB) ?? a.color
        let light = 0.299 * c.redComponent + 0.587 * c.greenComponent + 0.114 * c.blueComponent > 0.65
        return [
            .font: NSFont.systemFont(ofSize: a.fontSize * 0.85, weight: .semibold),
            .foregroundColor: light ? NSColor.black : NSColor.white,
        ]
    }

    /// The bubble (without its tail), top-left at `start`.
    static func calloutBubble(_ a: Annotation) -> CGRect {
        let s = (a.text as NSString).size(withAttributes: calloutAttributes(a))
        let padX = a.fontSize * 0.6, padY = a.fontSize * 0.35
        return CGRect(x: a.start.x, y: a.start.y, width: ceil(s.width) + 2 * padX, height: ceil(s.height) + 2 * padY)
    }

    static func calloutRect(_ a: Annotation) -> CGRect {
        let b = calloutBubble(a)
        return CGRect(x: b.minX, y: b.minY, width: b.width, height: b.height + a.fontSize * 0.5)
    }

    private static func drawCallout(_ a: Annotation) {
        let b = calloutBubble(a)
        let r = min(b.height / 2, a.fontSize * 0.5)
        let tail = a.fontSize * 0.5
        let path = NSBezierPath(roundedRect: b, xRadius: r, yRadius: r)
        let tx = b.minX + max(r, a.fontSize * 0.7)
        let t = NSBezierPath()
        t.move(to: CGPoint(x: tx, y: b.maxY - 1))
        t.line(to: CGPoint(x: tx + tail * 1.1, y: b.maxY - 1))
        t.line(to: CGPoint(x: tx - tail * 0.2, y: b.maxY + tail))
        t.close()
        path.append(t)
        withShapeShadow(a) {
            a.color.setFill()
            path.fill()
        }
        let padX = a.fontSize * 0.6, padY = a.fontSize * 0.35
        (a.text as NSString).draw(at: CGPoint(x: b.minX + padX, y: b.minY + padY), withAttributes: calloutAttributes(a))
    }

    // MARK: Focus

    /// Dims the image outside every spotlight rectangle (overlapping spotlights simply merge).
    static func drawSpotlights(_ spots: [Annotation], in bounds: CGRect, scale: CGFloat) {
        guard !spots.isEmpty, let ctx = NSGraphicsContext.current?.cgContext else { return }
        ctx.saveGState()
        ctx.beginTransparencyLayer(auxiliaryInfo: nil)
        ctx.setFillColor(NSColor.black.withAlphaComponent(0.55).cgColor)
        ctx.fill(bounds)
        ctx.setBlendMode(.clear)
        for s in spots {
            let r = s.rect
            let radius = min(10 * scale, r.width / 2, r.height / 2)
            ctx.addPath(CGPath(roundedRect: r, cornerWidth: radius, cornerHeight: radius, transform: nil))
            ctx.fillPath()
        }
        ctx.endTransparencyLayer()
        ctx.restoreGState()
    }

    /// A round loupe showing the screenshot under it at twice the size.
    private static func drawMagnifier(_ a: Annotation, base: CGImage) {
        let r = a.magnifierRadius
        guard r > 1 else { return }
        let c = a.start
        let circle = CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r)
        let zoom: CGFloat = 2
        withShapeShadow(a) {
            NSColor.white.setFill()
            NSBezierPath(ovalIn: circle).fill()
        }
        NSGraphicsContext.saveGraphicsState()
        NSBezierPath(ovalIn: circle).addClip()
        let full = CGSize(width: CGFloat(base.width), height: CGFloat(base.height))
        let dest = CGRect(x: c.x - c.x * zoom, y: c.y - c.y * zoom, width: full.width * zoom, height: full.height * zoom)
        NSGraphicsContext.current?.imageInterpolation = .high
        NSImage(cgImage: base, size: full).draw(in: dest, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
        NSGraphicsContext.restoreGraphicsState()
        let ring = NSBezierPath(ovalIn: circle)
        ring.lineWidth = max(2, a.width)
        a.color.setStroke()
        ring.stroke()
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
        case .callout:
            drawCallout(a)
        case .magnifier:
            drawMagnifier(a, base: base)
        case .spotlight:
            break   // drawn by drawSpotlights, before the other annotations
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
