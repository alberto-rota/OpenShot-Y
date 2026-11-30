import AppKit
import CoreImage
import CoreImage.CIFilterBuiltins
import SwiftUI
import UniformTypeIdentifiers

/// "Background" beautifier: puts the screenshot on a gradient, color, picture, wallpaper or a blurred copy of
/// itself, with padding, rounded corners and a shadow.
struct Backdrop: Equatable, Codable {
    enum Fill: String, Codable, CaseIterable, Identifiable {
        case gradient, solid, image, wallpaper, blur, none
        var id: String { rawValue }
        var label: String {
            switch self {
            case .gradient: return "Gradient"
            case .solid: return "Color"
            case .image: return "Image"
            case .wallpaper: return "Wallpaper"
            case .blur: return "Blur"
            case .none: return "None"
            }
        }
        var symbol: String {
            switch self {
            case .gradient: return "circle.lefthalf.filled"
            case .solid: return "paintbrush.fill"
            case .image: return "photo"
            case .wallpaper: return "menubar.dock.rectangle"
            case .blur: return "drop.halffull"
            case .none: return "circle.slash"
            }
        }
        var help: String {
            switch self {
            case .gradient: return "Gradient presets or your own two colors"
            case .solid: return "A single color"
            case .image: return "A picture from a file, the clipboard or dropped here"
            case .wallpaper: return "Your current desktop picture"
            case .blur: return "A blurred copy of the screenshot itself"
            case .none: return "Transparent (PNG)"
            }
        }
    }

    enum Aspect: String, Codable, CaseIterable, Identifiable {
        case auto, square, fourThree, threeTwo, sixteenNine, fourFive, nineSixteen
        var id: String { rawValue }
        var label: String {
            switch self {
            case .auto: return "Auto"
            case .square: return "1:1"
            case .fourThree: return "4:3"
            case .threeTwo: return "3:2"
            case .sixteenNine: return "16:9"
            case .fourFive: return "4:5"
            case .nineSixteen: return "9:16"
            }
        }
        var ratio: CGFloat? {
            switch self {
            case .auto: return nil
            case .square: return 1
            case .fourThree: return 4.0 / 3.0
            case .threeTwo: return 3.0 / 2.0
            case .sixteenNine: return 16.0 / 9.0
            case .fourFive: return 4.0 / 5.0
            case .nineSixteen: return 9.0 / 16.0
            }
        }
    }

    /// Codable sRGB color.
    struct RGBA: Equatable, Codable, Hashable {
        var r: CGFloat, g: CGFloat, b: CGFloat, a: CGFloat = 1
        init(r: CGFloat, g: CGFloat, b: CGFloat, a: CGFloat = 1) { self.r = r; self.g = g; self.b = b; self.a = a }
        init(_ hex: UInt32) {
            self.init(r: CGFloat((hex >> 16) & 0xFF) / 255, g: CGFloat((hex >> 8) & 0xFF) / 255, b: CGFloat(hex & 0xFF) / 255)
        }
        init(_ c: NSColor) {
            let s = c.usingColorSpace(.sRGB) ?? .white
            self.init(r: s.redComponent, g: s.greenComponent, b: s.blueComponent, a: s.alphaComponent)
        }
        var nsColor: NSColor { NSColor(srgbRed: r, green: g, blue: b, alpha: a) }
        var cgColor: CGColor { CGColor(srgbRed: r, green: g, blue: b, alpha: a) }
        var color: Color { Color(nsColor: nsColor) }
    }

    enum GradientStyle: String, Codable, CaseIterable, Identifiable {
        case linear, radial, mesh
        var id: String { rawValue }
        var label: String { rawValue.capitalized }
    }

    enum WindowAppearance: String, Codable, CaseIterable, Identifiable {
        case light, dark
        var id: String { rawValue }
        var label: String { rawValue.capitalized }
    }

    struct Preset {
        let name: String
        let colors: [RGBA]
    }

    var enabled = false              // the background fill; the window frame and glass work without it
    var keepOn = false               // start new editor windows with the background on
    var fill: Fill = .gradient
    var preset = 0                   // gradient preset; -1 = the custom colors below
    var customColors: [RGBA] = [RGBA(0x667EEA), RGBA(0xF093FB)]
    var angle: CGFloat = 135         // gradient direction, degrees: 0 = to top, 90 = to right, 135 = to bottom-right
    var solid = RGBA(0xF2F2F7)
    var imagePath: String?
    var recentImages: [String] = []
    var blur: CGFloat = 0            // blur of image / wallpaper fills, points
    var blurStrength: CGFloat = 40   // blur of the "Blur" fill, points
    var padding: CGFloat = 56        // points
    var cornerRadius: CGFloat = 12   // points
    var shadow: CGFloat = 0.6        // 0...1
    var aspect: Aspect = .auto
    var gradientStyle: GradientStyle = .linear
    var glass: CGFloat = 0           // frosted border around the screenshot, points; 0 = off
    var window = false               // macOS-style window frame around the screenshot
    var windowAppearance: WindowAppearance = .light
    var lightsOnRight = false        // traffic lights on the right of the title bar
    var windowTitle = ""             // per image: not saved

    /// Anything to composite: a background, a window frame or a glass frame.
    var isActive: Bool { enabled || window || glass > 0 }

    static let presets: [Preset] = [
        Preset(name: "Sunset", colors: [RGBA(0xFF5F6D), RGBA(0xFFC371)]),
        Preset(name: "Ocean", colors: [RGBA(0x2193B0), RGBA(0x6DD5ED)]),
        Preset(name: "Grape", colors: [RGBA(0x8E2DE2), RGBA(0x4A00E0)]),
        Preset(name: "Mint", colors: [RGBA(0x11998E), RGBA(0x38EF7D)]),
        Preset(name: "Peach", colors: [RGBA(0xFFB199), RGBA(0xFF0844)]),
        Preset(name: "Sky", colors: [RGBA(0xA1C4FD), RGBA(0xC2E9FB)]),
        Preset(name: "Aurora", colors: [RGBA(0x00C9FF), RGBA(0x92FE9D)]),
        Preset(name: "Candy", colors: [RGBA(0xFC5C7D), RGBA(0x6A82FB)]),
        Preset(name: "Dusk", colors: [RGBA(0x2C3E50), RGBA(0xFD746C)]),
        Preset(name: "Lemon", colors: [RGBA(0xF7971E), RGBA(0xFFD200)]),
        Preset(name: "Midnight", colors: [RGBA(0x0F2027), RGBA(0x203A43), RGBA(0x2C5364)]),
        Preset(name: "Rainbow", colors: [RGBA(0xFF6A88), RGBA(0xFFB86C), RGBA(0x7EE8FA), RGBA(0x9B8CFF)]),
        Preset(name: "Graphite", colors: [RGBA(0x232526), RGBA(0x414345)]),
        Preset(name: "Paper", colors: [RGBA(0xF5F5F7), RGBA(0xE3E3E8)]),
        Preset(name: "Lavender", colors: [RGBA(0xE0C3FC), RGBA(0x8EC5FC)]),
        Preset(name: "Coral", colors: [RGBA(0xFF9A8B), RGBA(0xFF6A88), RGBA(0xFF99AC)]),
        Preset(name: "Forest", colors: [RGBA(0x134E5E), RGBA(0x71B280)]),
        Preset(name: "Neon", colors: [RGBA(0x12C2E9), RGBA(0xC471ED), RGBA(0xF64F59)]),
        Preset(name: "Ember", colors: [RGBA(0xF12711), RGBA(0xF5AF19)]),
        Preset(name: "Arctic", colors: [RGBA(0xE0EAFC), RGBA(0xCFDEF3)]),
        Preset(name: "Royal", colors: [RGBA(0x141E30), RGBA(0x243B55)]),
        Preset(name: "Blush", colors: [RGBA(0xFFDEE9), RGBA(0xB5FFFC)]),
        Preset(name: "Cosmic", colors: [RGBA(0xFF00CC), RGBA(0x333399)]),
        Preset(name: "Dune", colors: [RGBA(0xFDFCFB), RGBA(0xE2D1C3)]),
        Preset(name: "Steel", colors: [RGBA(0x485563), RGBA(0x29323C)]),
    ]

    static let solidSwatches: [RGBA] = [RGBA(0xFFFFFF), RGBA(0xF2F2F7), RGBA(0xD1D1D6), RGBA(0x1C1C1E), RGBA(0x000000),
                                        RGBA(0xFFE8D6), RGBA(0xDDF4E4), RGBA(0xDCE9FF), RGBA(0xEDE3FF)]

    var gradientColors: [RGBA] {
        Self.presets.indices.contains(preset) ? Self.presets[preset].colors : customColors
    }

    init() {}

    // MARK: Persistence

    private enum CodingKeys: String, CodingKey {
        case enabled, keepOn, fill, preset, customColors, angle, solid, imagePath, recentImages, blur, blurStrength
        case padding, cornerRadius, shadow, aspect, gradientStyle, glass, window, windowAppearance, lightsOnRight
    }

    /// Tolerant decoding: settings saved by older versions (fewer keys, `shadow` as a Bool, the old
    /// "Transparent" preset) keep working.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        func v<T: Decodable>(_ k: CodingKeys, _ fallback: T) -> T { ((try? c.decodeIfPresent(T.self, forKey: k)) ?? nil) ?? fallback }
        enabled = v(.enabled, false)
        keepOn = v(.keepOn, false)
        preset = v(.preset, 0)
        fill = v(.fill, preset == 8 && !c.contains(.fill) ? .none : .gradient)   // old index 8 was "Transparent"
        if !c.contains(.fill), preset >= 8 { preset = preset == 8 ? 0 : preset }
        customColors = v(.customColors, customColors)
        if customColors.count < 2 { customColors = [RGBA(0x667EEA), RGBA(0xF093FB)] }
        angle = v(.angle, 135)
        solid = v(.solid, solid)
        imagePath = v(.imagePath, nil as String?)
        recentImages = v(.recentImages, [String]())
        blur = v(.blur, 0)
        blurStrength = v(.blurStrength, 40)
        padding = v(.padding, 56)
        cornerRadius = v(.cornerRadius, 12)
        if let s = try? c.decode(CGFloat.self, forKey: .shadow) { shadow = s }
        else if let on = try? c.decode(Bool.self, forKey: .shadow) { shadow = on ? 0.6 : 0 }
        aspect = v(.aspect, .auto)
        gradientStyle = v(.gradientStyle, .linear)
        glass = v(.glass, 0)
        window = v(.window, false)
        windowAppearance = v(.windowAppearance, .light)
        lightsOnRight = v(.lightsOnRight, false)
    }

    private static let storeKey = "backdrop.v1"

    /// Last-used settings; on only when "keep on" was chosen.
    static func load() -> Backdrop {
        guard let d = UserDefaults.standard.data(forKey: storeKey),
              var b = try? JSONDecoder().decode(Backdrop.self, from: d) else { return Backdrop() }
        b.enabled = b.keepOn
        if !b.keepOn { b.window = false; b.glass = 0 }
        b.preset = min(b.preset, presets.count - 1)
        b.recentImages = b.recentImages.filter { FileManager.default.fileExists(atPath: $0) }
        if let p = b.imagePath, !FileManager.default.fileExists(atPath: p) { b.imagePath = nil }
        return b
    }

    func save() {
        if let d = try? JSONEncoder().encode(self) { UserDefaults.standard.set(d, forKey: Self.storeKey) }
    }

    // MARK: Layout

    /// Output size and where the screenshot sits in it, in pixels (top-left origin). `scale` is pixels per point.
    func layout(imageSize s: CGSize, scale: CGFloat) -> (size: CGSize, imageRect: CGRect) {
        let pad = padding * scale
        let t = titleBarHeight(scale: scale), g = (glass * scale).rounded()
        let ow = s.width + 2 * g, oh = s.height + t + 2 * g      // glass + window + screenshot
        var w = ow + 2 * pad, h = oh + 2 * pad
        if let r = aspect.ratio {
            if w / h < r { w = h * r } else { h = w / r }
        }
        w = w.rounded(); h = h.rounded()
        let top = ((h - oh) / 2).rounded()
        let rect = CGRect(x: ((w - s.width) / 2).rounded(), y: top + g + t, width: s.width, height: s.height)
        return (CGSize(width: w, height: h), rect)
    }

    /// Height of the window title bar above the screenshot, pixels.
    func titleBarHeight(scale: CGFloat) -> CGFloat { window ? (28 * scale).rounded() : 0 }

    func cornerRadiusPixels(scale: CGFloat, imageSize s: CGSize) -> CGFloat {
        min(cornerRadius * scale, s.width / 2, s.height / 2)
    }

    // MARK: Rendering

    /// Composites `image` (pixels) onto the backdrop. `scale` is pixels per point.
    func apply(to image: CGImage, scale: CGFloat) -> CGImage {
        guard isActive else { return image }
        let isz = CGSize(width: image.width, height: image.height)
        let (size, r) = layout(imageSize: isz, scale: scale)
        guard let ctx = Self.context(size) else { return image }
        let radius = cornerRadiusPixels(scale: scale, imageSize: isz)
        drawBackground(in: ctx, size: size, imageRect: r, cornerRadius: radius, source: image, pxPerPoint: scale)
        let rect = CGRect(x: r.minX, y: size.height - r.maxY, width: r.width, height: r.height)   // y-up
        let card = CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: rect.height + titleBarHeight(scale: scale))
        ctx.saveGState()
        ctx.addPath(CGPath(roundedRect: card, cornerWidth: radius, cornerHeight: radius, transform: nil))
        ctx.clip()
        ctx.draw(image, in: rect)
        ctx.restoreGState()
        return ctx.makeImage() ?? image
    }

    /// Everything but the screenshot: the fill and the shadow under the screenshot's rect, at `size`
    /// pixels. Used for the live canvas preview (at a reduced size) and by `apply`.
    func renderBackground(size: CGSize, imageRect: CGRect, cornerRadius: CGFloat, source: CGImage, pxPerPoint: CGFloat) -> CGImage? {
        guard let ctx = Self.context(size) else { return nil }
        drawBackground(in: ctx, size: size, imageRect: imageRect, cornerRadius: cornerRadius, source: source, pxPerPoint: pxPerPoint)
        return ctx.makeImage()
    }

    /// `imageRect` is top-left origin; `ctx` is y-up. Sizes are in the context's pixels.
    private func drawBackground(in ctx: CGContext, size: CGSize, imageRect r: CGRect, cornerRadius radius: CGFloat,
                                source: CGImage, pxPerPoint k: CGFloat) {
        let full = CGRect(origin: .zero, size: size)
        func gradient() {
            let colors = gradientColors
            switch gradientStyle {
            case .linear: break
            case .radial: radialGradient(colors, in: ctx, size: size); return
            case .mesh: meshGradient(colors, in: ctx, size: size); return
            }
            if let grad = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: colors.map(\.cgColor) as CFArray, locations: nil) {
                let a = angle * .pi / 180
                let dir = CGPoint(x: sin(a), y: cos(a))   // y-up
                let half = abs(size.width / 2 * dir.x) + abs(size.height / 2 * dir.y)
                let c = CGPoint(x: size.width / 2, y: size.height / 2)
                ctx.drawLinearGradient(grad, start: CGPoint(x: c.x - dir.x * half, y: c.y - dir.y * half),
                                       end: CGPoint(x: c.x + dir.x * half, y: c.y + dir.y * half),
                                       options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
            }
        }
        switch enabled ? fill : .none {   // background off: transparent around the window / glass
        case .gradient:
            gradient()
        case .solid:
            ctx.setFillColor(solid.cgColor)
            ctx.fill(full)
        case .image:
            if let img = imagePath.flatMap(Self.loadImage) { Self.drawCover(img, in: ctx, size: size, blur: blur * k) }
        case .wallpaper:
            // Built-in dynamic wallpapers are not image files: use the gradient rather than nothing.
            if let img = Self.wallpaper() { Self.drawCover(img, in: ctx, size: size, blur: blur * k) } else { gradient() }
        case .blur:
            Self.drawCover(source, in: ctx, size: size, blur: max(4, blurStrength) * k, darken: 0.08)
        case .none:
            break
        }

        let t = window ? (28 * k).rounded() : 0, g = (glass * k).rounded()
        let rect = CGRect(x: r.minX, y: size.height - r.maxY, width: r.width, height: r.height)
        let card = CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: rect.height + t)   // window incl. title bar
        let outer = card.insetBy(dx: -g, dy: -g)
        let outerRadius = g > 0 ? radius + g : radius
        let behindGlass = g > 0 ? ctx.makeImage() : nil

        if shadow > 0.01 {
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -(3 + 10 * shadow) * k), blur: (10 + 34 * shadow) * k,
                          color: NSColor.black.withAlphaComponent(0.2 + 0.45 * shadow).cgColor)
            ctx.addPath(CGPath(roundedRect: outer, cornerWidth: outerRadius, cornerHeight: outerRadius, transform: nil))
            ctx.setFillColor(NSColor.black.cgColor)
            ctx.fillPath()
            ctx.restoreGState()
        }
        if let behindGlass { drawGlass(behindGlass, in: ctx, size: size, rect: outer, radius: outerRadius, k: k) }
        if window { drawTitleBar(in: ctx, card: card, height: t, radius: radius, k: k) }
    }

    // MARK: Gradients

    private func radialGradient(_ colors: [RGBA], in ctx: CGContext, size: CGSize) {
        guard let grad = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: colors.map(\.cgColor) as CFArray, locations: nil)
        else { return }
        // The glow starts where the angle points from (135° = top left).
        let a = (angle + 180) * .pi / 180
        let c = CGPoint(x: size.width / 2 + sin(a) * size.width * 0.3, y: size.height / 2 + cos(a) * size.height * 0.3)
        ctx.drawRadialGradient(grad, startCenter: c, startRadius: 0, endCenter: c, endRadius: hypot(size.width, size.height) * 0.85,
                               options: [.drawsAfterEndLocation])
    }

    /// Soft blobs of each colour over a blend of them all, like a mesh gradient. The angle turns the layout.
    private func meshGradient(_ colors: [RGBA], in ctx: CGContext, size: CGSize) {
        guard !colors.isEmpty, let cs = CGColorSpace(name: CGColorSpace.sRGB) else { return }
        let n = CGFloat(colors.count)
        let avg = RGBA(r: colors.map(\.r).reduce(0, +) / n, g: colors.map(\.g).reduce(0, +) / n, b: colors.map(\.b).reduce(0, +) / n)
        ctx.setFillColor(avg.cgColor)
        ctx.fill(CGRect(origin: .zero, size: size))
        let spots: [CGPoint] = [CGPoint(x: -0.35, y: 0.3), CGPoint(x: 0.35, y: 0.35), CGPoint(x: 0.3, y: -0.35), CGPoint(x: -0.3, y: -0.3)]
        let turn = (angle - 135) * .pi / 180
        let radius = max(size.width, size.height) * 0.75
        for (i, p) in spots.enumerated() {
            let col = colors[i % colors.count]
            let x = p.x * cos(turn) - p.y * sin(turn), y = p.x * sin(turn) + p.y * cos(turn)
            let c = CGPoint(x: size.width / 2 + x * size.width, y: size.height / 2 + y * size.height)
            var clear = col; clear.a = 0
            guard let grad = CGGradient(colorsSpace: cs, colors: [col.cgColor, clear.cgColor] as CFArray, locations: [0, 1]) else { continue }
            ctx.drawRadialGradient(grad, startCenter: c, startRadius: 0, endCenter: c, endRadius: radius, options: [])
        }
    }

    // MARK: Glass and window

    /// Frosted glass: the background behind `rect`, blurred and brightened, with a light edge.
    private func drawGlass(_ behind: CGImage, in ctx: CGContext, size: CGSize, rect: CGRect, radius: CGFloat, k: CGFloat) {
        let crop = CGRect(x: rect.minX, y: size.height - rect.maxY, width: rect.width, height: rect.height).integral
        guard let piece = behind.cropping(to: crop) else { return }
        let input = CIImage(cgImage: piece)
        let blur = CIFilter.gaussianBlur()
        blur.inputImage = input.clampedToExtent()
        blur.radius = Float(18 * k)
        let sat = CIFilter.colorControls()
        sat.inputImage = blur.outputImage
        sat.saturation = 1.35
        sat.brightness = 0.04
        let path = CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
        ctx.saveGState()
        ctx.addPath(path)
        ctx.clip()
        if let out = sat.outputImage?.cropped(to: input.extent), let cg = Self.ciContext.createCGImage(out, from: input.extent) {
            ctx.draw(cg, in: CGRect(x: rect.minX, y: rect.minY, width: crop.width, height: crop.height))
        }
        ctx.setFillColor(NSColor.white.withAlphaComponent(0.18).cgColor)
        ctx.fill(rect)
        ctx.restoreGState()
        ctx.saveGState()
        let edge = max(1, k * 0.75)
        ctx.addPath(CGPath(roundedRect: rect.insetBy(dx: edge / 2, dy: edge / 2), cornerWidth: radius, cornerHeight: radius, transform: nil))
        ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.45).cgColor)
        ctx.setLineWidth(edge)
        ctx.strokePath()
        ctx.restoreGState()
    }

    /// macOS-style title bar above the screenshot: traffic lights and a centred title.
    private func drawTitleBar(in ctx: CGContext, card: CGRect, height t: CGFloat, radius: CGFloat, k: CGFloat) {
        let dark = windowAppearance == .dark
        let bar = CGRect(x: card.minX, y: card.maxY - t, width: card.width, height: t)
        ctx.saveGState()
        ctx.addPath(CGPath(roundedRect: card, cornerWidth: radius, cornerHeight: radius, transform: nil))
        ctx.clip()
        ctx.setFillColor((dark ? RGBA(0x2D2C30) : RGBA(0xEDEBEE)).cgColor)
        ctx.fill(bar)
        ctx.setFillColor(NSColor.black.withAlphaComponent(dark ? 0.55 : 0.1).cgColor)
        ctx.fill(CGRect(x: bar.minX, y: bar.minY, width: bar.width, height: max(1, k * 0.5)))
        ctx.restoreGState()

        let d = 12 * k, step = 20 * k
        let lights: [(UInt32, UInt32)] = [(0xFF5F57, 0xE0443E), (0xFEBC2E, 0xDEA123), (0x28C840, 0x1AAB29)]
        for (i, l) in lights.enumerated() {
            let cx = lightsOnRight ? card.maxX - 20 * k - CGFloat(2 - i) * step : card.minX + 20 * k + CGFloat(i) * step
            let circle = CGRect(x: cx - d / 2, y: bar.midY - d / 2, width: d, height: d)
            ctx.setFillColor(RGBA(l.0).cgColor)
            ctx.fillEllipse(in: circle)
            ctx.setStrokeColor(RGBA(l.1).cgColor)
            ctx.setLineWidth(max(0.5, 0.5 * k))
            ctx.strokeEllipse(in: circle.insetBy(dx: 0.25 * k, dy: 0.25 * k))
        }

        let title = windowTitle.trimmingCharacters(in: .whitespaces)
        guard !title.isEmpty else { return }
        let style = NSMutableParagraphStyle()
        style.alignment = .center
        style.lineBreakMode = .byTruncatingTail
        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 13 * k, weight: .semibold),
            .foregroundColor: dark ? NSColor(white: 0.86, alpha: 1) : NSColor(white: 0.3, alpha: 1),
            .paragraphStyle: style,
        ]
        let side = 20 * k + 2 * step + d + 12 * k          // keep clear of the lights on both sides
        let textH = ceil(NSFont.systemFont(ofSize: 13 * k, weight: .semibold).boundingRectForFont.height)
        let textRect = CGRect(x: bar.minX + side, y: bar.midY - textH / 2 - 1 * k, width: max(0, bar.width - 2 * side), height: textH)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: false)
        (title as NSString).draw(with: textRect, options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine], attributes: attrs)
        NSGraphicsContext.restoreGraphicsState()
    }

    private static func context(_ size: CGSize) -> CGContext? {
        guard let cs = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        return CGContext(data: nil, width: max(1, Int(size.width.rounded())), height: max(1, Int(size.height.rounded())),
                         bitsPerComponent: 8, bytesPerRow: 0, space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
    }

    private static let ciContext = CIContext(options: [.useSoftwareRenderer: false])

    /// Draws `img` scaled to cover `size` (centered crop), optionally blurred (radius in pixels).
    private static func drawCover(_ img: CGImage, in ctx: CGContext, size: CGSize, blur: CGFloat, darken: CGFloat = 0) {
        let iw = CGFloat(img.width), ih = CGFloat(img.height)
        guard iw > 0, ih > 0 else { return }
        let k = max(size.width / iw, size.height / ih)
        let dw = iw * k, dh = ih * k
        let dest = CGRect(x: (size.width - dw) / 2, y: (size.height - dh) / 2, width: dw, height: dh)
        ctx.saveGState()
        ctx.clip(to: CGRect(origin: .zero, size: size))
        ctx.interpolationQuality = .high
        if blur > 0.5 {
            // Blur at a reduced size: much faster, and a big blur hides the lower resolution.
            let work = min(1, 900 / max(dw, dh))
            let input = CIImage(cgImage: img)
                .transformed(by: CGAffineTransform(scaleX: k * work, y: k * work))
            let f = CIFilter.gaussianBlur()
            f.inputImage = input.clampedToExtent()
            f.radius = Float(blur * work)
            if let out = f.outputImage?.cropped(to: input.extent), let cg = ciContext.createCGImage(out, from: input.extent) {
                ctx.draw(cg, in: dest)
            } else {
                ctx.draw(img, in: dest)
            }
        } else {
            ctx.draw(img, in: dest)
        }
        if darken > 0 {
            ctx.setFillColor(NSColor.black.withAlphaComponent(darken).cgColor)
            ctx.fill(CGRect(origin: .zero, size: size))
        }
        ctx.restoreGState()
    }

    // MARK: Images

    private static let imageCache = NSCache<NSString, CGImageWrapper>()
    private final class CGImageWrapper { let image: CGImage; init(_ i: CGImage) { image = i } }

    static func loadImage(_ path: String) -> CGImage? {
        if let hit = imageCache.object(forKey: path as NSString) { return hit.image }
        guard let ns = NSImage(contentsOfFile: path),
              let cg = ns.cgImage(forProposedRect: nil, context: nil, hints: nil) else { return nil }
        imageCache.setObject(CGImageWrapper(cg), forKey: path as NSString)
        return cg
    }

    /// The desktop picture: the image file if it can be read, else the wallpaper as captured from the screen.
    static func wallpaper() -> CGImage? { wallpaperFile() ?? capturedWallpaper }

    /// The wallpaper as macOS draws it, for when the file can't be read (a deleted file, dynamic, photo
    /// or aerial wallpapers). Filled in by `captureWallpaper()`.
    nonisolated(unsafe) static var capturedWallpaper: CGImage?

    /// Captures the wallpaper window of the screen under the pointer (no icons or windows on it).
    @MainActor
    static func captureWallpaper() async -> CGImage? {
        let screen = NSScreen.underMouse.cgFrame
        let list = (CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]]) ?? []
        let desktop = Int(CGWindowLevelForKey(.desktopWindow))
        let match = list.first { w in
            guard (w[kCGWindowName as String] as? String) == "Wallpaper",
                  let layer = w[kCGWindowLayer as String] as? Int, layer <= desktop,
                  let b = w[kCGWindowBounds as String] as? NSDictionary,
                  let r = CGRect(dictionaryRepresentation: b) else { return false }
            return r.intersects(screen)
        }
        guard let id = (match?[kCGWindowNumber as String] as? NSNumber)?.uint32Value,
              let (img, _) = try? await ScreenCapture.captureWindow(id: CGWindowID(id), shadow: false) else { return nil }
        capturedWallpaper = img
        return img
    }

    /// The desktop picture of the screen under the mouse, if it is a readable image file.
    static func wallpaperFile() -> CGImage? {
        guard let url = NSWorkspace.shared.desktopImageURL(for: NSScreen.underMouse) else { return nil }
        var path = url.path
        var isDir: ObjCBool = false
        if FileManager.default.fileExists(atPath: path, isDirectory: &isDir), isDir.boolValue {
            // A folder of pictures: use the first image in it.
            let files = (try? FileManager.default.contentsOfDirectory(atPath: path)) ?? []
            guard let first = files.sorted().first(where: { ["jpg", "jpeg", "png", "heic", "tiff"].contains(($0 as NSString).pathExtension.lowercased()) })
            else { return nil }
            path = (path as NSString).appendingPathComponent(first)
        }
        return loadImage(path)
    }

    static var wallpaperAvailable: Bool { wallpaper() != nil }

    /// Folder for the pictures used as backgrounds (copied so moving the original does not break them).
    private static var imagesFolder: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let dir = base.appendingPathComponent("OpenShot/Backgrounds", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    /// Stores a copy of the picture and returns its path.
    static func importImage(_ image: NSImage) -> String? {
        guard let tiff = image.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff),
              let png = rep.representation(using: .png, properties: [:]) else { return nil }
        let url = imagesFolder.appendingPathComponent(UUID().uuidString + ".png")
        do { try png.write(to: url) } catch { return nil }
        return url.path
    }

    static func importImage(at url: URL) -> String? {
        guard let img = NSImage(contentsOf: url) else { return nil }
        return importImage(img)
    }

    /// Makes `path` the current picture and puts it first in the recents.
    mutating func useImage(_ path: String) {
        imagePath = path
        fill = .image
        enabled = true
        recentImages.removeAll { $0 == path }
        recentImages.insert(path, at: 0)
        if recentImages.count > 8 {
            for old in recentImages.dropFirst(8) where old.hasPrefix(Self.imagesFolder.path) {
                try? FileManager.default.removeItem(atPath: old)
            }
            recentImages = Array(recentImages.prefix(8))
        }
    }

    static func downscaled(_ image: CGImage, maxSide: CGFloat) -> (CGImage, CGFloat) {
        let k = min(1, maxSide / CGFloat(max(image.width, image.height)))
        guard k < 1 else { return (image, 1) }
        let w = Int(CGFloat(image.width) * k), h = Int(CGFloat(image.height) * k)
        guard let cs = CGColorSpace(name: CGColorSpace.sRGB),
              let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: cs,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return (image, 1) }
        ctx.interpolationQuality = .high
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
        return (ctx.makeImage() ?? image, k)
    }
}
