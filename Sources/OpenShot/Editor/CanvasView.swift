import AppKit
import SwiftUI

/// Interactive annotation canvas. Displays the image fitted to the view; all model geometry is in image pixels.
final class CanvasView: NSView, NSTextFieldDelegate {
    let model: EditorModel
    private var current: Annotation?
    private var dragOrigin: CGPoint?
    private var movingID: UUID?
    private var didCheckpointMove = false
    private var cropStart: CGPoint?
    private var textField: NSTextField?
    private var textAnchor: CGPoint?

    init(model: EditorModel) {
        self.model = model
        super.init(frame: .zero)
    }

    required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    // MARK: Geometry

    /// Scale and the view position of image pixel (0, 0). With a background on, the whole composition
    /// (background + image) is fitted, so the image sits inside it.
    private var fit: (k: CGFloat, offset: CGPoint) {
        let comp = model.composition
        let cw = comp.size.width, ch = comp.size.height
        let pad: CGFloat = 24
        let k = max(0.01, min((bounds.width - 2 * pad) / cw, (bounds.height - 2 * pad) / ch, 1 / model.scale))
        let origin = CGPoint(x: ((bounds.width - cw * k) / 2).rounded(), y: ((bounds.height - ch * k) / 2).rounded())
        return (k, CGPoint(x: origin.x + comp.imageRect.minX * k, y: origin.y + comp.imageRect.minY * k))
    }

    private func toImage(_ p: CGPoint) -> CGPoint {
        let f = fit
        return CGPoint(x: (p.x - f.offset.x) / f.k, y: (p.y - f.offset.y) / f.k)
    }

    private func toView(_ p: CGPoint) -> CGPoint {
        let f = fit
        return CGPoint(x: p.x * f.k + f.offset.x, y: p.y * f.k + f.offset.y)
    }

    // MARK: Drawing

    override func draw(_ dirtyRect: NSRect) {
        NSColor(white: 0.13, alpha: 1).setFill()
        bounds.fill()
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        let f = fit
        ctx.saveGState()
        ctx.translateBy(x: f.offset.x, y: f.offset.y)
        ctx.scaleBy(x: f.k, y: f.k)

        if let bg = model.backgroundPreview() {
            // Live background: drawn exactly where it will be in the output, then the image clipped to its corners.
            let comp = model.composition
            let r = CGRect(x: -comp.imageRect.minX, y: -comp.imageRect.minY, width: comp.size.width, height: comp.size.height)
            ctx.interpolationQuality = .high
            NSImage(cgImage: bg, size: r.size).draw(in: r, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
            NSGraphicsContext.saveGraphicsState()
            let radius = model.contentCornerRadius
            NSBezierPath(roundedRect: model.contentClipRect, xRadius: radius, yRadius: radius).addClip()
            model.renderContent(extra: current)
            NSGraphicsContext.restoreGraphicsState()
        } else {
            // Drop shadow under the image.
            NSGraphicsContext.saveGraphicsState()
            let shadow = NSShadow()
            shadow.shadowBlurRadius = 18 / f.k
            shadow.shadowColor = NSColor.black.withAlphaComponent(0.5)
            shadow.set()
            NSColor.black.setFill()
            model.imageRect.fill()
            NSGraphicsContext.restoreGraphicsState()
            model.renderContent(extra: current)
        }

        if let id = model.selectedID, let a = model.annotations.first(where: { $0.id == id }) {
            let p = NSBezierPath(rect: a.bounds.insetBy(dx: -4 / f.k, dy: -4 / f.k))
            p.lineWidth = 1.5 / f.k
            p.setLineDash([6 / f.k, 4 / f.k], count: 2, phase: 0)
            NSColor.controlAccentColor.setStroke()
            p.stroke()
        }

        if let crop = model.cropRect {
            let dim = NSBezierPath(rect: model.imageRect)
            dim.append(NSBezierPath(rect: crop))
            dim.windingRule = .evenOdd
            NSColor.black.withAlphaComponent(0.55).setFill()
            dim.fill()
            let border = NSBezierPath(rect: crop)
            border.lineWidth = 1.5 / f.k
            NSColor.white.setStroke()
            border.stroke()
            let label = "\(Int(crop.width)) × \(Int(crop.height))  ·  Return to crop" as NSString
            let attrs: [NSAttributedString.Key: Any] = [
                .font: NSFont.systemFont(ofSize: 12 / f.k, weight: .medium),
                .foregroundColor: NSColor.white,
                .backgroundColor: NSColor.black.withAlphaComponent(0.6),
            ]
            label.draw(at: CGPoint(x: crop.minX, y: crop.maxY + 6 / f.k), withAttributes: attrs)
        }
        ctx.restoreGState()
    }

    // MARK: Mouse

    override func mouseDown(with event: NSEvent) {
        commitText()
        window?.makeFirstResponder(self)
        let p = toImage(convert(event.locationInWindow, from: nil))
        let tool = model.tool

        switch tool {
        case .select:
            let tol = 8 / fit.k
            if let hit = model.annotations.last(where: { $0.hitTest(p, tolerance: tol) }) {
                model.selectedID = hit.id
                movingID = hit.id
                dragOrigin = p
                didCheckpointMove = false
            } else {
                model.selectedID = nil
            }
        case .text, .callout:
            beginText(at: p, kind: tool == .callout ? .callout : .text)
        case .counter:
            model.checkpoint()
            model.annotations.append(Annotation(kind: .counter, start: p, color: model.color,
                                                width: model.strokeWidthPixels, fontSize: model.fontSizePixels,
                                                number: model.nextCounter))
        case .crop:
            cropStart = p
            model.cropRect = nil
        default:
            if let kind = tool.dragKind {
                current = Annotation(kind: kind, start: p, color: model.color,
                                     width: model.strokeWidthPixels, fontSize: model.fontSizePixels)
            }
        }
    }

    override func mouseDragged(with event: NSEvent) {
        var p = toImage(convert(event.locationInWindow, from: nil))
        let shift = event.modifierFlags.contains(.shift)

        if let id = movingID, let o = dragOrigin {
            if !didCheckpointMove { model.checkpoint(); didCheckpointMove = true }
            model.move(id, by: CGSize(width: p.x - o.x, height: p.y - o.y))
            dragOrigin = p
            return
        }
        if let s = cropStart {
            model.cropRect = CGRect(x: min(s.x, p.x), y: min(s.y, p.y), width: abs(p.x - s.x), height: abs(p.y - s.y))
                .intersection(model.imageRect)
            return
        }
        guard var c = current else { return }
        switch c.kind {
        case .pen, .highlighter:
            c.points.append(p)
        case .line, .arrow:
            if shift { p = snapAngle(from: c.start, to: p) }
            c.end = p
        default:
            if shift {
                let side = max(abs(p.x - c.start.x), abs(p.y - c.start.y))
                p = CGPoint(x: c.start.x + side * (p.x < c.start.x ? -1 : 1), y: c.start.y + side * (p.y < c.start.y ? -1 : 1))
            }
            c.end = p
        }
        current = c
        needsDisplay = true
    }

    override func mouseUp(with event: NSEvent) {
        if let c = current {
            current = nil
            if c.isMeaningful {
                model.checkpoint()
                model.annotations.append(c)
            }
        }
        movingID = nil
        dragOrigin = nil
        cropStart = nil
        needsDisplay = true
    }

    private func snapAngle(from s: CGPoint, to p: CGPoint) -> CGPoint {
        let dx = p.x - s.x, dy = p.y - s.y
        let len = hypot(dx, dy)
        let step = CGFloat.pi / 4
        let angle = (atan2(dy, dx) / step).rounded() * step
        return CGPoint(x: s.x + cos(angle) * len, y: s.y + sin(angle) * len)
    }

    // MARK: Keyboard

    override func keyDown(with event: NSEvent) {
        switch event.keyCode {
        case 51, 117:   // delete, forward delete
            model.deleteSelected()
            return
        case 53:        // escape
            model.selectedID = nil
            model.cropRect = nil
            return
        case 36, 76:    // return, enter
            if model.tool == .crop { model.applyCrop(); return }
        default:
            break
        }
        let mods = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        if mods.isDisjoint(with: [.command, .control, .option]),
           let ch = event.charactersIgnoringModifiers?.lowercased().first,
           let tool = Tool.allCases.first(where: { $0.key == ch }) {
            model.tool = tool
            return
        }
        super.keyDown(with: event)
    }

    // MARK: Text

    private var textKind: Annotation.Kind = .text

    private func beginText(at p: CGPoint, kind: Annotation.Kind) {
        textKind = kind
        let f = fit
        let fieldFont = NSFont.systemFont(ofSize: model.fontSizePixels * f.k, weight: .bold)
        let field = NSTextField(string: "")
        field.font = fieldFont
        field.textColor = model.color
        field.isBordered = false
        field.drawsBackground = true
        field.backgroundColor = NSColor.black.withAlphaComponent(0.25)
        field.focusRingType = .none
        field.placeholderString = "Text"
        field.delegate = self
        let vp = toView(p)
        field.frame = CGRect(x: vp.x - 2, y: vp.y, width: 200, height: ceil(fieldFont.boundingRectForFont.height) + 4)
        addSubview(field)
        window?.makeFirstResponder(field)
        textField = field
        textAnchor = p
    }

    func controlTextDidChange(_ obj: Notification) {
        guard let field = textField else { return }
        let w = (field.stringValue as NSString).size(withAttributes: [.font: field.font as Any]).width
        field.frame.size.width = max(200, w + 24)
    }

    func controlTextDidEndEditing(_ obj: Notification) {
        commitText()
    }

    private func commitText() {
        guard let field = textField, let anchor = textAnchor else { return }
        textField = nil
        textAnchor = nil
        let text = field.stringValue
        field.removeFromSuperview()
        window?.makeFirstResponder(self)
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        model.checkpoint()
        model.annotations.append(Annotation(kind: textKind, start: anchor, color: model.color,
                                            width: model.strokeWidthPixels, fontSize: model.fontSizePixels, text: text))
    }

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: model.tool == .select ? .arrow : (model.tool == .text || model.tool == .callout ? .iBeam : .crosshair))
    }
}

struct CanvasRepresentable: NSViewRepresentable {
    @ObservedObject var model: EditorModel

    func makeNSView(context: Context) -> CanvasView {
        let view = CanvasView(model: model)
        model.redraw = { [weak view] in view?.needsDisplay = true }
        return view
    }

    func updateNSView(_ nsView: CanvasView, context: Context) {
        nsView.needsDisplay = true
        nsView.window?.invalidateCursorRects(for: nsView)
    }
}
