import AppKit
import SwiftUI

/// "Background" beautifier: puts the screenshot on a gradient with padding, rounded corners and a shadow.
struct Backdrop: Equatable, Codable {
    var enabled = false
    var padding: CGFloat = 56        // points
    var cornerRadius: CGFloat = 12   // points
    var shadow = true
    var preset = 0
    var aspect: Aspect = .auto

    enum Aspect: String, Codable, CaseIterable, Identifiable {
        case auto, square, fourThree, sixteenNine
        var id: String { rawValue }
        var label: String {
            switch self {
            case .auto: return "Auto"
            case .square: return "1:1"
            case .fourThree: return "4:3"
            case .sixteenNine: return "16:9"
            }
        }
        var ratio: CGFloat? {
            switch self {
            case .auto: return nil
            case .square: return 1
            case .fourThree: return 4.0 / 3.0
            case .sixteenNine: return 16.0 / 9.0
            }
        }
    }

    struct Preset {
        let name: String
        let colors: [NSColor]   // empty = transparent
    }

    private static func c(_ hex: UInt32) -> NSColor {
        NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }

    static let presets: [Preset] = [
        Preset(name: "Sunset", colors: [c(0xFF5F6D), c(0xFFC371)]),
        Preset(name: "Ocean", colors: [c(0x2193B0), c(0x6DD5ED)]),
        Preset(name: "Grape", colors: [c(0x8E2DE2), c(0x4A00E0)]),
        Preset(name: "Mint", colors: [c(0x11998E), c(0x38EF7D)]),
        Preset(name: "Peach", colors: [c(0xFFB199), c(0xFF0844)]),
        Preset(name: "Sky", colors: [c(0xA1C4FD), c(0xC2E9FB)]),
        Preset(name: "Graphite", colors: [c(0x232526), c(0x414345)]),
        Preset(name: "Paper", colors: [c(0xF5F5F7), c(0xE3E3E8)]),
        Preset(name: "Transparent", colors: []),
    ]

    private static let storeKey = "backdrop.v1"

    /// Last-used settings, always starting disabled.
    static func load() -> Backdrop {
        guard let d = UserDefaults.standard.data(forKey: storeKey),
              var b = try? JSONDecoder().decode(Backdrop.self, from: d) else { return Backdrop() }
        b.enabled = false
        b.preset = min(max(0, b.preset), presets.count - 1)
        return b
    }

    func save() {
        if let d = try? JSONEncoder().encode(self) { UserDefaults.standard.set(d, forKey: Self.storeKey) }
    }

    /// Composites `image` (pixels) onto the backdrop. `scale` is pixels per point.
    func apply(to image: CGImage, scale: CGFloat) -> CGImage {
        guard enabled else { return image }
        let iw = CGFloat(image.width), ih = CGFloat(image.height)
        let pad = padding * scale
        var w = iw + 2 * pad, h = ih + 2 * pad
        if let r = aspect.ratio {
            if w / h < r { w = h * r } else { h = w / r }
        }
        guard let cs = CGColorSpace(name: CGColorSpace.sRGB),
              let ctx = CGContext(data: nil, width: Int(w.rounded()), height: Int(h.rounded()), bitsPerComponent: 8,
                                  bytesPerRow: 0, space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return image }

        let colors = Self.presets[min(preset, Self.presets.count - 1)].colors
        if !colors.isEmpty,
           let grad = CGGradient(colorsSpace: cs, colors: colors.map(\.cgColor) as CFArray, locations: nil) {
            ctx.drawLinearGradient(grad, start: CGPoint(x: 0, y: h), end: CGPoint(x: w, y: 0), options: [])
        }

        let rect = CGRect(x: ((w - iw) / 2).rounded(), y: ((h - ih) / 2).rounded(), width: iw, height: ih)
        let r = min(cornerRadius * scale, rect.width / 2, rect.height / 2)
        let path = CGPath(roundedRect: rect, cornerWidth: r, cornerHeight: r, transform: nil)
        if shadow {
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -10 * scale), blur: 36 * scale,
                          color: NSColor.black.withAlphaComponent(0.45).cgColor)
            ctx.addPath(path)
            ctx.setFillColor(NSColor.black.cgColor)
            ctx.fillPath()
            ctx.restoreGState()
        }
        ctx.saveGState()
        ctx.addPath(path)
        ctx.clip()
        ctx.draw(image, in: rect)
        ctx.restoreGState()
        return ctx.makeImage() ?? image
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

struct BackdropPanel: View {
    @ObservedObject var model: EditorModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Toggle("Add background", isOn: $model.backdrop.enabled).toggleStyle(.switch)

            LazyVGrid(columns: Array(repeating: GridItem(.fixed(30), spacing: 8), count: 9), spacing: 8) {
                ForEach(Backdrop.presets.indices, id: \.self) { i in
                    swatch(i)
                        .onTapGesture {
                            model.backdrop.preset = i
                            model.backdrop.enabled = true
                        }
                        .help(Backdrop.presets[i].name)
                }
            }

            Grid(alignment: .leading, horizontalSpacing: 10, verticalSpacing: 8) {
                GridRow {
                    Text("Padding")
                    Slider(value: $model.backdrop.padding, in: 0...160)
                }
                GridRow {
                    Text("Corners")
                    Slider(value: $model.backdrop.cornerRadius, in: 0...40)
                }
                GridRow {
                    Text("Ratio")
                    Picker("", selection: $model.backdrop.aspect) {
                        ForEach(Backdrop.Aspect.allCases) { Text($0.label).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                }
            }
            Toggle("Shadow", isOn: $model.backdrop.shadow)

            Image(nsImage: model.backdropPreview())
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(maxWidth: .infinity, maxHeight: 200)
                .background(checkerboard)
                .clipShape(RoundedRectangle(cornerRadius: 6))

            Text("Applied when you copy, save, pin or drag the image.")
                .font(.caption).foregroundStyle(.secondary)
        }
        .padding(14)
        .frame(width: 340)
        .onAppear { model.refreshBackdropPreviewBase() }
    }

    private var checkerboard: some View {
        Rectangle().fill(Color.gray.opacity(0.15))
    }

    @ViewBuilder
    private func swatch(_ i: Int) -> some View {
        let colors = Backdrop.presets[i].colors
        let selected = model.backdrop.preset == i
        ZStack {
            if colors.isEmpty {
                RoundedRectangle(cornerRadius: 6).fill(Color.gray.opacity(0.2))
                Image(systemName: "circle.slash").font(.system(size: 12)).foregroundStyle(.secondary)
            } else {
                RoundedRectangle(cornerRadius: 6)
                    .fill(LinearGradient(colors: colors.map { Color(nsColor: $0) }, startPoint: .topLeading, endPoint: .bottomTrailing))
            }
        }
        .frame(width: 30, height: 30)
        .overlay(RoundedRectangle(cornerRadius: 6).stroke(selected ? Color.accentColor : Color.gray.opacity(0.4), lineWidth: selected ? 2.5 : 1))
    }
}
