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

    struct Preset {
        let name: String
        let colors: [RGBA]
    }

    var enabled = false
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
        case padding, cornerRadius, shadow, aspect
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
    }

    private static let storeKey = "backdrop.v1"

    /// Last-used settings; on only when "keep on" was chosen.
    static func load() -> Backdrop {
        guard let d = UserDefaults.standard.data(forKey: storeKey),
              var b = try? JSONDecoder().decode(Backdrop.self, from: d) else { return Backdrop() }
        b.enabled = b.keepOn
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
        var w = s.width + 2 * pad, h = s.height + 2 * pad
        if let r = aspect.ratio {
            if w / h < r { w = h * r } else { h = w / r }
        }
        w = w.rounded(); h = h.rounded()
        let rect = CGRect(x: ((w - s.width) / 2).rounded(), y: ((h - s.height) / 2).rounded(), width: s.width, height: s.height)
        return (CGSize(width: w, height: h), rect)
    }

    func cornerRadiusPixels(scale: CGFloat, imageSize s: CGSize) -> CGFloat {
        min(cornerRadius * scale, s.width / 2, s.height / 2)
    }

    // MARK: Rendering

    /// Composites `image` (pixels) onto the backdrop. `scale` is pixels per point.
    func apply(to image: CGImage, scale: CGFloat) -> CGImage {
        guard enabled else { return image }
        let isz = CGSize(width: image.width, height: image.height)
        let (size, r) = layout(imageSize: isz, scale: scale)
        guard let ctx = Self.context(size) else { return image }
        let radius = cornerRadiusPixels(scale: scale, imageSize: isz)
        drawBackground(in: ctx, size: size, imageRect: r, cornerRadius: radius, source: image, pxPerPoint: scale)
        let rect = CGRect(x: r.minX, y: size.height - r.maxY, width: r.width, height: r.height)   // y-up
        ctx.saveGState()
        ctx.addPath(CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil))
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
        switch fill {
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

        guard shadow > 0.01 else { return }
        let rect = CGRect(x: r.minX, y: size.height - r.maxY, width: r.width, height: r.height)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -(3 + 10 * shadow) * k), blur: (10 + 34 * shadow) * k,
                      color: NSColor.black.withAlphaComponent(0.2 + 0.45 * shadow).cgColor)
        ctx.addPath(CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil))
        ctx.setFillColor(NSColor.black.cgColor)
        ctx.fillPath()
        ctx.restoreGState()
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

    /// The desktop picture of the screen under the mouse, if it is a readable image file.
    static func wallpaper() -> CGImage? {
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
