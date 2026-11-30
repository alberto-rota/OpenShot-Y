import AppKit
import CoreImage
import CoreImage.CIFilterBuiltins

enum Tool: String, CaseIterable, Identifiable {
    case select, arrow, line, rect, filledRect, ellipse, pen, highlighter, text, callout, counter, spotlight, magnifier, blur, pixelate, crop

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
        case .callout: return "text.bubble"
        case .counter: return "1.circle"
        case .spotlight: return "flashlight.on.fill"
        case .magnifier: return "plus.magnifyingglass"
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
        case .callout: return "Callout: text in a bubble (K)"
        case .counter: return "Counter (N)"
        case .spotlight: return "Spotlight: dim everything else (S)"
        case .magnifier: return "Magnifier: drag from the centre outwards (M)"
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
        case .callout: return "k"
        case .counter: return "n"
        case .spotlight: return "s"
        case .magnifier: return "m"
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
        case .spotlight: return .spotlight
        case .magnifier: return .magnifier
        default: return nil
        }
    }
}

/// Feature groups the editor toolbar shows tools in, left to right.
enum ToolGroup: String, CaseIterable, Identifiable {
    case adjust, shapes, draw, annotate, focus, privacy

    var id: String { rawValue }

    var title: String {
        switch self {
        case .adjust: return "Select & Crop"
        case .shapes: return "Shapes"
        case .draw: return "Draw"
        case .annotate: return "Annotate"
        case .focus: return "Focus"
        case .privacy: return "Privacy"
        }
    }

    var symbol: String {
        switch self {
        case .adjust: return "crop"
        case .shapes: return "square.on.circle"
        case .draw: return "pencil.tip"
        case .annotate: return "textformat"
        case .focus: return "scope"
        case .privacy: return "eye.slash"
        }
    }

    var tools: [Tool] {
        switch self {
        case .adjust: return [.select, .crop]
        case .shapes: return [.arrow, .line, .rect, .filledRect, .ellipse]
        case .draw: return [.pen, .highlighter]
        case .annotate: return [.text, .callout, .counter]
        case .focus: return [.spotlight, .magnifier]
        case .privacy: return [.blur, .pixelate]
        }
    }
}

/// One annotation. All geometry is in image pixel coordinates, top-left origin.
struct Annotation: Identifiable {
    enum Kind { case arrow, line, rect, filledRect, ellipse, pen, highlighter, text, callout, counter, spotlight, magnifier, blur, pixelate }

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
    /// Magnifier: `start` is the centre, `end` a point on the edge.
    var magnifierRadius: CGFloat { hypot(end.x - start.x, end.y - start.y) }

    var bounds: CGRect {
        switch kind {
        case .pen, .highlighter:
            let xs = points.map(\.x), ys = points.map(\.y)
            guard let minX = xs.min(), let maxX = xs.max(), let minY = ys.min(), let maxY = ys.max() else { return .zero }
            let pad = kind == .highlighter ? width * 2 : width
            return CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY).insetBy(dx: -pad, dy: -pad)
        case .text:
            return CGRect(origin: start, size: AnnotationRenderer.textSize(self))
        case .callout:
            return AnnotationRenderer.calloutRect(self)
        case .magnifier:
            let r = magnifierRadius
            return CGRect(x: start.x - r, y: start.y - r, width: 2 * r, height: 2 * r).insetBy(dx: -width, dy: -width)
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
        case .magnifier: return magnifierRadius > 8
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

    @Published var backdrop = Backdrop.load() {
        didSet { if backdrop != oldValue { backdrop.save(); redraw?() } }
    }
    @Published var showInspector = UserDefaults.standard.object(forKey: "editor.showInspector") as? Bool ?? true {
        didSet { UserDefaults.standard.set(showInspector, forKey: "editor.showInspector") }
    }
    private var backgroundCache: (key: BackgroundKey, image: CGImage)?
    private struct BackgroundKey: Equatable { let backdrop: Backdrop; let size: CGSize; let base: ObjectIdentifier }

    /// Even margins (auto-padding) applied in the editor: kept so the margin can still be changed.
    private struct Balance {
        let source: CGImage                 // the image before balancing
        let analysis: AutoPadding.Analysis  // of `source`
        var offset: CGSize                  // how far the content moved, pixels
        var output: CGImage
    }
    private var balance: Balance?
    @Published private(set) var autoMargin: CGFloat = 16   // points, what auto-padding chose

    private var undoStack: [(CGImage, [Annotation])] = []
    private var redoStack: [(CGImage, [Annotation])] = []

    init(item: CaptureItem) {
        self.item = item
        self.scale = item.scale
        self.baseImage = item.image
        backdrop.windowTitle = item.context.window ?? item.context.app ?? "Untitled"
        // The wallpaper file often can't be read (deleted, dynamic, photos); capture it as shown instead.
        if Backdrop.wallpaperFile() == nil {
            Task { @MainActor [weak self] in
                guard await Backdrop.captureWallpaper() != nil, let self else { return }
                self.backgroundCache = nil
                self.objectWillChange.send()
                self.redraw?()
            }
        }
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
        let all = annotations + (extra.map { [$0] } ?? [])
        // Spotlights first, all together, so the other annotations stay bright on top of the dimming.
        AnnotationRenderer.drawSpotlights(all.filter { $0.kind == .spotlight }, in: imageRect, scale: scale)
        for a in all where a.kind != .spotlight { AnnotationRenderer.draw(a, base: baseImage, effects: effects, scale: scale) }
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

    // MARK: Even margins

    /// Whether the current image is the balanced one (undo, crop… end it).
    var isBalanced: Bool { balance.map { $0.output === baseImage } ?? false }

    /// The margin in points of the balanced image.
    var balanceMargin: CGFloat { balance.map { ($0.analysis.padding / scale).rounded() } ?? autoMargin }

    /// Content-aware padding: equal margins around whatever is on a solid background. Undoable; a second
    /// call puts the original margins back.
    func toggleBalance() {
        if isBalanced, let b = balance {
            checkpoint()
            shiftAnnotations(by: CGSize(width: -b.offset.width, height: -b.offset.height))
            balance = nil
            setBase(b.source)
            return
        }
        switch AutoPadding.analyze(baseImage, minPadding: 16 * scale) {
        case .success(let a):
            guard case .success(let r) = AutoPadding.render(baseImage, a) else { return }
            checkpoint()
            autoMargin = (a.padding / scale).rounded()
            balance = Balance(source: baseImage, analysis: a, offset: r.offset, output: r.image)
            shiftAnnotations(by: r.offset)
            setBase(r.image)
        case .failure(let f):
            Toast.show(f.message, symbol: "rectangle.dashed")
        }
    }

    /// Changes the margin of the balanced image, live (no undo step per change).
    func setBalanceMargin(_ points: CGFloat) {
        guard isBalanced, var b = balance else { return }
        let a = AutoPadding.Analysis(content: b.analysis.content, padding: (max(0, points) * scale).rounded(),
                                     background: b.analysis.background)
        guard case .success(let r) = AutoPadding.render(b.source, a) else { return }
        shiftAnnotations(by: CGSize(width: r.offset.width - b.offset.width, height: r.offset.height - b.offset.height))
        b = Balance(source: b.source, analysis: a, offset: r.offset, output: r.image)
        balance = b
        setBase(r.image)
    }

    private func shiftAnnotations(by d: CGSize) {
        annotations = annotations.map { var x = $0; x.move(by: d); return x }
    }

    private func setBase(_ image: CGImage) {
        effects.clear()
        cropRect = nil
        baseImage = image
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

    // MARK: Background preview

    /// What the canvas shows, in image pixels: the full output size and where the screenshot sits in it.
    var composition: (size: CGSize, imageRect: CGRect) {
        backdrop.isActive ? backdrop.layout(imageSize: imageRect.size, scale: scale) : (imageRect.size, imageRect)
    }

    /// The screenshot's rounded shape in image pixels: taller than the image when a window title bar sits above it.
    var contentClipRect: CGRect {
        guard backdrop.isActive else { return imageRect }
        let t = backdrop.titleBarHeight(scale: scale)
        return CGRect(x: 0, y: -t, width: imageRect.width, height: imageRect.height + t)
    }

    var contentCornerRadius: CGFloat {
        backdrop.isActive ? backdrop.cornerRadiusPixels(scale: scale, imageSize: imageRect.size) : 0
    }

    /// The background (fill + shadow) at a preview resolution, cached until a setting or the image changes.
    func backgroundPreview() -> CGImage? {
        guard backdrop.isActive else { return nil }
        let comp = composition
        let key = BackgroundKey(backdrop: backdrop, size: comp.size, base: ObjectIdentifier(baseImage))
        if let c = backgroundCache, c.key == key { return c.image }
        let k = min(1, 1400 / max(comp.size.width, comp.size.height))
        let r = comp.imageRect
        let small = CGRect(x: r.minX * k, y: r.minY * k, width: r.width * k, height: r.height * k)
        let blurSource = Backdrop.downscaled(baseImage, maxSide: 900).0
        guard let img = backdrop.renderBackground(size: CGSize(width: comp.size.width * k, height: comp.size.height * k),
                                                  imageRect: small, cornerRadius: contentCornerRadius * k,
                                                  source: blurSource, pxPerPoint: scale * k) else { return nil }
        backgroundCache = (key, img)
        return img
    }

    func exportItem() -> CaptureItem {
        let out = CaptureItem(image: backdrop.apply(to: flattened(), scale: scale), scale: scale)
        out.fileURL = item.fileURL
        out.context = item.context
        return out
    }
}
