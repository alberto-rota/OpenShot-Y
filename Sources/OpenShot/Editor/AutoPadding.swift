import AppKit

/// Content-aware "balance padding": finds the background color around the edges, finds the bounding box of
/// everything that is not background, and rebuilds the image with equal margins on all four sides.
enum AutoPadding {
    struct Result {
        let image: CGImage
        /// How far the content moved, in pixels (top-left origin). Used to shift annotations.
        let offset: CGSize
    }

    enum Failure: Error {
        case unreadable, nonUniformBackground, noContent

        var message: String {
            switch self {
            case .unreadable: return "Couldn't read the image"
            case .nonUniformBackground: return "Background isn't a solid color, can't balance padding"
            case .noContent: return "No content found to balance"
            }
        }
    }

    /// What `balance` would do, without building the image: used for the live preview while selecting.
    struct Analysis {
        let content: CGRect      // pixel rect of the content, top-left origin
        let padding: CGFloat     // margin that will be applied on every side, in pixels
        let background: (Int, Int, Int, Int)   // premultiplied RGBA
        var outputSize: CGSize { CGSize(width: content.width + 2 * padding, height: content.height + 2 * padding) }
    }

    /// - Parameters:
    ///   - padding: target margin in pixels; nil uses the average of the current four margins.
    ///   - minPadding: lower bound for the automatic margin, in pixels.
    static func analyze(_ image: CGImage, padding: CGFloat? = nil, minPadding: CGFloat = 16) -> Swift.Result<Analysis, Failure> {
        let w = image.width, h = image.height
        guard w > 4, h > 4, let cs = CGColorSpace(name: CGColorSpace.sRGB),
              let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: cs,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return .failure(.unreadable) }
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
        guard let raw = ctx.data else { return .failure(.unreadable) }
        let px = raw.bindMemory(to: UInt8.self, capacity: w * h * 4)   // row 0 = top of the image

        // 1. Background = most common (quantized) color on the outer 2px border.
        var counts: [UInt32: Int] = [:]
        var sums: [UInt32: (Int, Int, Int, Int)] = [:]
        var borderTotal = 0
        func sample(_ x: Int, _ y: Int) {
            let i = (y * w + x) * 4
            let p = (Int(px[i]), Int(px[i + 1]), Int(px[i + 2]), Int(px[i + 3]))
            let key = UInt32(p.0 >> 3) << 15 | UInt32(p.1 >> 3) << 10 | UInt32(p.2 >> 3) << 5 | UInt32(p.3 >> 6)
            counts[key, default: 0] += 1
            let s = sums[key] ?? (0, 0, 0, 0)
            sums[key] = (s.0 + p.0, s.1 + p.1, s.2 + p.2, s.3 + p.3)
            borderTotal += 1
        }
        for x in 0..<w { for y in [0, 1, h - 2, h - 1] { sample(x, y) } }
        for y in 2..<(h - 2) { for x in [0, 1, w - 2, w - 1] { sample(x, y) } }
        guard let (bgKey, bgCount) = counts.max(by: { $0.value < $1.value }),
              Double(bgCount) / Double(borderTotal) > 0.6, let s = sums[bgKey] else {
            return .failure(.nonUniformBackground)
        }
        let bg = (s.0 / bgCount, s.1 / bgCount, s.2 / bgCount, s.3 / bgCount)

        // 2. Content bounding box: rows/columns with enough pixels that differ from the background.
        let tolerance = 40      // sum of absolute channel differences
        var rowHits = [Int](repeating: 0, count: h)
        var colHits = [Int](repeating: 0, count: w)
        colHits.withUnsafeMutableBufferPointer { cols in
            for y in 0..<h {
                var hits = 0
                var i = y * w * 4
                for x in 0..<w {
                    let d = abs(Int(px[i]) - bg.0) + abs(Int(px[i + 1]) - bg.1) + abs(Int(px[i + 2]) - bg.2) + abs(Int(px[i + 3]) - bg.3)
                    if d > tolerance { hits += 1; cols[x] += 1 }
                    i += 4
                }
                rowHits[y] = hits
            }
        }
        // Ignore isolated specks (JPEG noise, antialiasing dust).
        let minHits = 2
        guard let top = rowHits.firstIndex(where: { $0 >= minHits }),
              let bottom = rowHits.lastIndex(where: { $0 >= minHits }),
              let left = colHits.firstIndex(where: { $0 >= minHits }),
              let right = colHits.lastIndex(where: { $0 >= minHits }) else { return .failure(.noContent) }

        let content = CGRect(x: left, y: top, width: right - left + 1, height: bottom - top + 1)
        let margins = [CGFloat(left), CGFloat(w - 1 - right), CGFloat(top), CGFloat(h - 1 - bottom)]
        let pad = (padding ?? max(minPadding, margins.reduce(0, +) / 4)).rounded()
        return .success(Analysis(content: content, padding: pad, background: bg))
    }

    static func balance(_ image: CGImage, padding: CGFloat? = nil, minPadding: CGFloat = 16) -> Swift.Result<Result, Failure> {
        switch analyze(image, padding: padding, minPadding: minPadding) {
        case .failure(let f): return .failure(f)
        case .success(let a): return render(image, a)
        }
    }

    /// Rebuilds the image: background fill + content crop centered with equal margins.
    static func render(_ image: CGImage, _ a: Analysis) -> Swift.Result<Result, Failure> {
        let content = a.content, pad = a.padding, bg = a.background
        guard let cs = CGColorSpace(name: CGColorSpace.sRGB), let crop = image.cropping(to: content) else { return .failure(.unreadable) }
        let nw = Int(content.width + 2 * pad), nh = Int(content.height + 2 * pad)
        guard let out = CGContext(data: nil, width: nw, height: nh, bitsPerComponent: 8, bytesPerRow: 0, space: cs,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return .failure(.unreadable) }
        let alpha = CGFloat(bg.3) / 255
        // Pixel values are premultiplied; un-premultiply for the fill color.
        let un: (Int) -> CGFloat = { alpha > 0 ? min(1, CGFloat($0) / 255 / alpha) : 0 }
        out.setFillColor(CGColor(srgbRed: un(bg.0), green: un(bg.1), blue: un(bg.2), alpha: alpha))
        out.fill(CGRect(x: 0, y: 0, width: nw, height: nh))
        out.draw(crop, in: CGRect(x: pad, y: pad, width: content.width, height: content.height))
        guard let result = out.makeImage() else { return .failure(.unreadable) }
        return .success(Result(image: result, offset: CGSize(width: pad - content.minX, height: pad - content.minY)))
    }
}
