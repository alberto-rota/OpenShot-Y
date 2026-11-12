import AppKit
import CoreImage
import CoreImage.CIFilterBuiltins

enum Tool: String, CaseIterable, Identifiable {
    case select, arrow, line, rect, filledRect, ellipse, pen, highlighter, text, counter, blur, pixelate, crop

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .select: return "cursorarrow"
        case .arrow: return "arrow.up.right"
        case .line: return "line.diagonal"
        case .rect: return "rectangle"
        case .filledRect: return "rectangle.fill"
        case .ellipse: return "circle"
        case .pen: return "pencil.tip"
        case .highlighter: return "highlighter"
        case .text: return "textformat"
        case .counter: return "1.circle"
        case .blur: return "drop.halffull"
        case .pixelate: return "square.grid.3x3.fill"
        case .crop: return "crop"
        }
    }

    var label: String {
        switch self {
        case .select: return "Select / Move (V)"
        case .arrow: return "Arrow (A)"
        case .line: return "Line (L)"
        case .rect: return "Rectangle (R)"
        case .filledRect: return "Filled Rectangle (F)"
        case .ellipse: return "Ellipse (O)"
        case .pen: return "Pen (P)"
        case .highlighter: return "Highlighter (H)"
        case .text: return "Text (T)"
        case .counter: return "Counter (N)"
        case .blur: return "Blur (B)"
        case .pixelate: return "Pixelate (X)"
        case .crop: return "Crop (C), Return to apply"
        }
    }

    var key: Character {
        switch self {
        case .select: return "v"
        case .arrow: return "a"
        case .line: return "l"
        case .rect: return "r"
        case .filledRect: return "f"
        case .ellipse: return "o"
        case .pen: return "p"
        case .highlighter: return "h"
        case .text: return "t"
        case .counter: return "n"
        case .blur: return "b"
        case .pixelate: return "x"
        case .crop: return "c"
        }
    }

    /// The annotation kind a drag with this tool creates.
    var dragKind: Annotation.Kind? {
        switch self {
        case .arrow: return .arrow
        case .line: return .line
        case .rect: return .rect
        case .filledRect: return .filledRect
        case .ellipse: return .ellipse
        case .pen: return .pen
        case .highlighter: return .highlighter
        case .blur: return .blur
        case .pixelate: return .pixelate
        default: return nil
        }
    }
}

/// One annotation. All geometry is in image pixel coordinates, top-left origin.
struct Annotation: Identifiable {
    enum Kind { case arrow, line, rect, filledRect, ellipse, pen, highlighter, text, counter, blur, pixelate }

    let id: UUID
    var kind: Kind
    var start: CGPoint
    var end: CGPoint
    var points: [CGPoint]
    var color: NSColor
    var width: CGFloat
    var text: String
    var fontSize: CGFloat
    var number: Int

    init(kind: Kind, start: CGPoint, end: CGPoint? = nil, color: NSColor, width: CGFloat,
         fontSize: CGFloat, text: String = "", number: Int = 0) {
        self.id = UUID()
        self.kind = kind
        self.start = start
        self.end = end ?? start
        self.points = (kind == .pen || kind == .highlighter) ? [start] : []
        self.color = color
        self.width = width
        self.text = text
        self.fontSize = fontSize
        self.number = number
    }

    var rect: CGRect {
        CGRect(x: min(start.x, end.x), y: min(start.y, end.y), width: abs(end.x - start.x), height: abs(end.y - start.y))
    }

    var counterRadius: CGFloat { fontSize * 0.75 }

    var bounds: CGRect {
        switch kind {
        case .pen, .highlighter:
            let xs = points.map(\.x), ys = points.map(\.y)
            guard let minX = xs.min(), let maxX = xs.max(), let minY = ys.min(), let maxY = ys.max() else { return .zero }
            let pad = kind == .highlighter ? width * 2 : width
            return CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY).insetBy(dx: -pad, dy: -pad)
        case .text:
            return CGRect(origin: start, size: AnnotationRenderer.textSize(self))
        case .counter:
            let r = counterRadius
            return CGRect(x: start.x - r, y: start.y - r, width: 2 * r, height: 2 * r)
        default:
            return rect.insetBy(dx: -width / 2, dy: -width / 2)
        }
    }

    var isMeaningful: Bool {
        switch kind {
        case .pen, .highlighter: return points.count > 1
        default: return hypot(end.x - start.x, end.y - start.y) > 3
        }
    }

    func hitTest(_ p: CGPoint, tolerance: CGFloat) -> Bool {
        switch kind {
        case .line, .arrow:
            return Self.distance(p, start, end) <= width / 2 + tolerance
        case .pen, .highlighter:
            let w = kind == .highlighter ? width * 2 : width / 2
            return zip(points, points.dropFirst()).contains { Self.distance(p, $0, $1) <= w + tolerance }
        default:
            return bounds.insetBy(dx: -tolerance, dy: -tolerance).contains(p)
        }
    }

    mutating func move(by d: CGSize) {
        start.x += d.width; start.y += d.height
        end.x += d.width; end.y += d.height
        points = points.map { CGPoint(x: $0.x + d.width, y: $0.y + d.height) }
    }

    static func distance(_ p: CGPoint, _ a: CGPoint, _ b: CGPoint) -> CGFloat {
        let dx = b.x - a.x, dy = b.y - a.y
        let len2 = dx * dx + dy * dy
        guard len2 > 0 else { return hypot(p.x - a.x, p.y - a.y) }
        let t = max(0, min(1, ((p.x - a.x) * dx + (p.y - a.y) * dy) / len2))
        return hypot(p.x - (a.x + t * dx), p.y - (a.y + t * dy))
    }
}

/// Caches blurred / pixelated patches of the base image.
final class EffectCache {
    private struct Entry { let rect: CGRect; let kind: Annotation.Kind; let base: ObjectIdentifier; let image: CGImage }
    private var entries: [UUID: Entry] = [:]
    private let context = CIContext(options: [.useSoftwareRenderer: false])

    func clear() { entries.removeAll() }

    func image(for a: Annotation, base: CGImage, scale: CGFloat) -> (CGImage, CGRect)? {
        let bounds = CGRect(x: 0, y: 0, width: base.width, height: base.height)
        let r = a.rect.integral.intersection(bounds)
        guard r.width >= 2, r.height >= 2 else { return nil }
        let baseID = ObjectIdentifier(base)
        if let e = entries[a.id], e.rect == r, e.kind == a.kind, e.base == baseID { return (e.image, r) }
        guard let crop = base.cropping(to: r) else { return nil }

        let input = CIImage(cgImage: crop)
        let output: CIImage?
        switch a.kind {
        case .blur:
            let f = CIFilter.gaussianBlur()
            f.inputImage = input.clampedToExtent()
            f.radius = Float(10 * scale)
            output = f.outputImage?.cropped(to: input.extent)
        case .pixelate:
            let f = CIFilter.pixellate()
            f.inputImage = input.clampedToExtent()
            f.scale = Float(max(4, 10 * scale))
            f.center = .zero
            output = f.outputImage?.cropped(to: input.extent)
        default:
            output = nil
        }
        guard let output, let cg = context.createCGImage(output, from: input.extent) else { return nil }
        entries[a.id] = Entry(rect: r, kind: a.kind, base: baseID, image: cg)
        return (cg, r)
    }
}

@MainActor
final class EditorModel: ObservableObject {
    let item: CaptureItem
    let scale: CGFloat
    let effects = EffectCache()
    var redraw: (() -> Void)?

    @Published var baseImage: CGImage { didSet { redraw?() } }
    @Published var annotations: [Annotation] = [] { didSet { redraw?() } }
    @Published var selectedID: UUID? { didSet { redraw?() } }
    @Published var cropRect: CGRect? { didSet { redraw?() } }
    @Published var tool: Tool = .arrow {
        didSet {
            if tool != .crop { cropRect = nil }
            if tool != .select { selectedID = nil }
        }
    }
    @Published var color: NSColor = .systemRed {
        didSet { updateSelected { $0.color = color } }
    }
    @Published var lineWidth: CGFloat = 4 {
        didSet {
            let w = lineWidth * scale, fs = fontSize * scale
            updateSelected { $0.width = w; $0.fontSize = fs }
        }
    }

    @Published var backdrop = Backdrop.load() { didSet { if backdrop != oldValue { backdrop.save() } } }
    @Published var showBackdrop = false
    private var backdropPreviewBase: (CGImage, CGFloat)?

    private var undoStack: [(CGImage, [Annotation])] = []
    private var redoStack: [(CGImage, [Annotation])] = []

    init(item: CaptureItem) {
        self.item = item
        self.scale = item.scale
        self.baseImage = item.image
    }

    /// Font size in points, derived from the stroke width.
    var fontSize: CGFloat { 12 + lineWidth * 3 }
    var strokeWidthPixels: CGFloat { lineWidth * scale }
    var fontSizePixels: CGFloat { fontSize * scale }
    var nextCounter: Int { (annotations.filter { $0.kind == .counter }.map(\.number).max() ?? 0) + 1 }
    var imageRect: CGRect { CGRect(x: 0, y: 0, width: baseImage.width, height: baseImage.height) }

    func checkpoint() {
        undoStack.append((baseImage, annotations))
        if undoStack.count > 200 { undoStack.removeFirst() }
        redoStack.removeAll()
    }

    func undo() {
        guard let s = undoStack.popLast() else { return }
        redoStack.append((baseImage, annotations))
        selectedID = nil
        baseImage = s.0
        annotations = s.1
    }

    func redo() {
        guard let s = redoStack.popLast() else { return }
        undoStack.append((baseImage, annotations))
        selectedID = nil
        baseImage = s.0
        annotations = s.1
    }

    func deleteSelected() {
        guard let id = selectedID else { return }
        checkpoint()
        annotations.removeAll { $0.id == id }
        selectedID = nil
    }

    func move(_ id: UUID, by d: CGSize) {
        guard let i = annotations.firstIndex(where: { $0.id == id }) else { return }
        annotations[i].move(by: d)
    }

    private func updateSelected(_ change: (inout Annotation) -> Void) {
        guard let id = selectedID, let i = annotations.firstIndex(where: { $0.id == id }) else { return }
        change(&annotations[i])
    }

    func applyCrop() {
        guard let r0 = cropRect else { return }
        let r = r0.integral.intersection(imageRect)
        guard r.width >= 2, r.height >= 2, let cropped = baseImage.cropping(to: r) else { return }
        checkpoint()
        let d = CGSize(width: -r.minX, height: -r.minY)
        annotations = annotations.map { var a = $0; a.move(by: d); return a }
        effects.clear()
        cropRect = nil
        baseImage = cropped
    }

    /// Draws the base image and all annotations into the current (flipped, image-pixel) graphics context.
    func renderContent(extra: Annotation? = nil) {
        NSImage(cgImage: baseImage, size: imageRect.size)
            .draw(in: imageRect, from: .zero, operation: .copy, fraction: 1, respectFlipped: true, hints: nil)
        for a in annotations { AnnotationRenderer.draw(a, base: baseImage, effects: effects, scale: scale) }
        if let extra { AnnotationRenderer.draw(extra, base: baseImage, effects: effects, scale: scale) }
    }

    /// The final image with annotations burned in.
    func flattened() -> CGImage {
        let w = baseImage.width, h = baseImage.height
        guard let cs = CGColorSpace(name: CGColorSpace.sRGB),
              let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return baseImage }
        ctx.translateBy(x: 0, y: CGFloat(h))
        ctx.scaleBy(x: 1, y: -1)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: true)
        renderContent()
        NSGraphicsContext.restoreGraphicsState()
        return ctx.makeImage() ?? baseImage
    }

    /// Content-aware padding: equal margins around whatever is on a solid background. Undoable.
    func balancePadding() {
        switch AutoPadding.balance(baseImage, minPadding: 16 * scale) {
        case .success(let r):
            checkpoint()
            annotations = annotations.map { var x = $0; x.move(by: r.offset); return x }
            effects.clear()
            cropRect = nil
            baseImage = r.image
            backdropPreviewBase = nil
        case .failure(let f):
            Toast.show(f.message, symbol: "rectangle.dashed")
        }
    }

    @Published var redacting = false

    /// Finds emails, keys, card numbers… with on-device OCR and covers each with an editable annotation. Undoable.
    func redactSensitive() {
        guard !redacting else { return }
        redacting = true
        let image = baseImage
        Task { @MainActor in
            let found = await Redactor.detect(in: image)
            redacting = false
            guard baseImage === image else { return }   // image changed (crop/undo) while scanning
            guard !found.isEmpty else {
                Toast.show("No sensitive info found", symbol: "checkmark.shield")
                return
            }
            checkpoint()
            let style = Prefs.redactStyle
            let kind: Annotation.Kind = style == .box ? .filledRect : (style == .blur ? .blur : .pixelate)
            let added = found.map { f -> Annotation in
                let r = Redactor.padded(f.rect, scale: scale, in: imageRect)
                return Annotation(kind: kind, start: r.origin, end: CGPoint(x: r.maxX, y: r.maxY),
                                  color: .black, width: strokeWidthPixels, fontSize: fontSizePixels)
            }
            annotations += added
            Toast.show("Redacted \(Redactor.summary(found)) · ⌘Z to undo", symbol: "eye.slash", duration: 2.5)
        }
    }

    /// Re-renders the small image used by the Background popover preview.
    func refreshBackdropPreviewBase() {
        backdropPreviewBase = Backdrop.downscaled(flattened(), maxSide: 640)
        objectWillChange.send()
    }

    func backdropPreview() -> NSImage {
        if backdropPreviewBase == nil { backdropPreviewBase = Backdrop.downscaled(flattened(), maxSide: 640) }
        let (img, k) = backdropPreviewBase!
        var b = backdrop
        b.enabled = true
        let out = backdrop.enabled ? b.apply(to: img, scale: scale * k) : img
        return NSImage(cgImage: out, size: CGSize(width: out.width, height: out.height))
    }

    func exportItem() -> CaptureItem {
        let out = CaptureItem(image: backdrop.apply(to: flattened(), scale: scale), scale: scale)
        out.fileURL = item.fileURL
        out.context = item.context
        return out
    }
}
