import CoreGraphics
import Foundation

/// Stitches successive frames of a scrolling region into one tall image.
///
/// Frames are tightly packed BGRA (row 0 = top). Each frame is matched against the previous one by
/// comparing compact per-row luminance profiles, which tolerates small rendering differences, sticky
/// headers / footers that do not move, scrolling in either direction (content above the starting point
/// is inserted below the sticky header), and frames that arrive while nothing moved.
/// If a frame cannot be matched (scrolled too far between two frames), the last good frame stays the
/// reference, so scrolling back a little re-synchronises instead of breaking the capture.
final class ScrollStitcher {
    struct Frame {
        let pixels: [UInt8]
        let width: Int
        let height: Int
    }

    private struct Profile {
        let bins: [Int32]          // height * binCount luminance sums
        let informative: [Bool]    // row has visible structure (not a flat color)
        let edge: [Bool]           // row differs from the row above (good anchor)
    }

    private(set) var width = 0
    private(set) var canvasRows = 0
    private(set) var lostSync = false
    private(set) var header = 0
    private(set) var footer = 0
    let maxHeight: Int

    private var canvas: [UInt8] = []
    private var refFrame: Frame?
    private var refProfile: Profile?
    private var canvasBottom = 0           // row of the reference frame where the canvas ends (may exceed frame height)
    private var contentTop = 0             // row of the reference frame showing the canvas's first content row (may be negative)
    private var bandsCommitted = false
    private var failures = 0

    // Profile geometry
    private var binCount = 0
    private var binWidth = 0
    private var usableWidth = 0
    private var tolerance: Int32 = 0

    // Downscaled copy for the live preview.
    let previewWidth = 160
    private(set) var previewStep = 1
    private var preview: [UInt8] = []
    private var previewW = 0

    init(maxHeight: Int = 30_000) {
        self.maxHeight = maxHeight
    }

    var height: Int { canvasRows + (bandsCommitted ? footer : 0) }

    /// Adds a frame. Returns true when new rows were added (below or above).
    @discardableResult
    func add(_ frame: Frame) -> Bool {
        if refFrame == nil { return start(with: frame) }
        guard frame.width == width, let ref = refFrame, frame.height == ref.height, let refProfile else { return false }
        let h = frame.height
        let cur = profile(frame)

        // Rows that did not move at all: nothing scrolled, or sticky bars.
        var same = 0, informative = 0
        for y in 0..<h where cur.informative[y] {
            informative += 1
            if rowDistance(refProfile, y, cur, y) <= tolerance { same += 1 }
        }
        if informative == 0 || Double(same) >= 0.97 * Double(informative) {
            refFrame = frame                 // refresh (cursor blinks, animations)
            self.refProfile = cur
            lostSync = false
            failures = 0
            return false
        }

        let (top, bottom) = bandsCommitted ? (header, footer) : staticBands(refProfile, cur, height: h)
        guard let d = findShift(ref: refProfile, cur: cur, height: h, top: top, bottom: bottom) else {
            failures += 1
            if failures >= 2 { lostSync = true }
            return false
        }
        failures = 0
        lostSync = false
        if d == 0 {
            refFrame = frame
            self.refProfile = cur
            return false
        }

        if !bandsCommitted {
            bandsCommitted = true
            header = top
            footer = bottom
            // The first frame included the footer; take it off the canvas until the end.
            if footer > 0 {
                truncateCanvas(to: canvasRows - footer)
                canvasBottom = h - footer
            }
            contentTop = header
        }

        canvasBottom -= d
        contentTop -= d
        let contentEnd = h - footer
        var appended = false
        // Scrolled up past the starting point: insert the newly visible rows under the header.
        if contentTop > header, canvasRows < maxHeight {
            let to = min(contentTop, contentEnd)
            let count = min(to - header, maxHeight - canvasRows)
            if count > 0 {
                prepend(frame, rows: (to - count)..<to)
                appended = true
            }
            contentTop = header
        }
        if canvasBottom < contentEnd, canvasRows < maxHeight {
            let from = max(canvasBottom, header)
            let count = min(contentEnd - from, maxHeight - canvasRows)
            if count > 0 {
                append(frame, rows: from..<(from + count))
                appended = true
            }
        }
        canvasBottom = max(canvasBottom, contentEnd)
        refFrame = frame
        self.refProfile = cur
        return appended
    }

    /// The stitched image, with the sticky footer (if any) once at the bottom.
    func makeImage() -> CGImage? {
        guard width > 0, canvasRows > 0 else { return nil }
        var buffer = canvas
        if bandsCommitted, footer > 0, let ref = refFrame {
            let rowBytes = width * 4
            buffer.append(contentsOf: ref.pixels[((ref.height - footer) * rowBytes)..<(ref.height * rowBytes)])
        }
        return Self.image(buffer, width: width, height: buffer.count / (width * 4))
    }

    func makePreview() -> CGImage? {
        guard previewW > 0, !preview.isEmpty else { return nil }
        return Self.image(preview, width: previewW, height: preview.count / (previewW * 4))
    }

    // MARK: Canvas

    private func start(with frame: Frame) -> Bool {
        width = frame.width
        usableWidth = max(8, frame.width - min(frame.width / 10, 40))   // ignore the scroll bar column
        binCount = max(8, min(64, usableWidth / 6))
        binWidth = max(1, usableWidth / binCount)
        tolerance = Int32(binWidth * binCount * 3)                       // ≈3 luminance levels per pixel
        previewStep = max(1, frame.width / previewWidth)
        previewW = (frame.width + previewStep - 1) / previewStep
        refFrame = frame
        refProfile = profile(frame)
        canvasBottom = frame.height
        append(frame, rows: 0..<min(frame.height, maxHeight))
        return true
    }

    private func append(_ frame: Frame, rows: Range<Int>) {
        let rowBytes = width * 4
        canvas.append(contentsOf: frame.pixels[(rows.lowerBound * rowBytes)..<(rows.upperBound * rowBytes)])
        for (i, y) in rows.enumerated() {
            let canvasRow = canvasRows + i
            guard canvasRow % previewStep == 0 else { continue }
            let base = y * rowBytes
            for x in stride(from: 0, to: width, by: previewStep) {
                let p = base + x * 4
                preview.append(frame.pixels[p]); preview.append(frame.pixels[p + 1])
                preview.append(frame.pixels[p + 2]); preview.append(frame.pixels[p + 3])
            }
        }
        canvasRows += rows.count
    }

    /// Inserts rows right after the sticky header at the top of the canvas.
    private func prepend(_ frame: Frame, rows: Range<Int>) {
        let rowBytes = width * 4
        canvas.insert(contentsOf: frame.pixels[(rows.lowerBound * rowBytes)..<(rows.upperBound * rowBytes)], at: header * rowBytes)
        canvasRows += rows.count
        rebuildPreview()
    }

    private func rebuildPreview() {
        preview.removeAll(keepingCapacity: true)
        let rowBytes = width * 4
        for y in stride(from: 0, to: canvasRows, by: previewStep) {
            let base = y * rowBytes
            for x in stride(from: 0, to: width, by: previewStep) {
                let p = base + x * 4
                preview.append(canvas[p]); preview.append(canvas[p + 1]); preview.append(canvas[p + 2]); preview.append(canvas[p + 3])
            }
        }
    }

    private func truncateCanvas(to rows: Int) {
        let rows = max(0, rows)
        canvas.removeLast((canvasRows - rows) * width * 4)
        canvasRows = rows
        let previewRows = (rows + previewStep - 1) / previewStep
        preview.removeLast(preview.count - previewRows * previewW * 4)
    }

    // MARK: Matching

    private func profile(_ f: Frame) -> Profile {
        let h = f.height, w = f.width, nb = binCount, bw = binWidth
        var bins = [Int32](repeating: 0, count: h * nb)
        var informative = [Bool](repeating: false, count: h)
        var edge = [Bool](repeating: false, count: h)
        let flat = Int32(bw * 4)
        f.pixels.withUnsafeBufferPointer { px in
            bins.withUnsafeMutableBufferPointer { out in
                for y in 0..<h {
                    var p = y * w * 4
                    var lo = Int32.max, hi = Int32.min
                    for b in 0..<nb {
                        var sum: Int32 = 0
                        for _ in 0..<bw {
                            // BGRA → luminance
                            sum += (Int32(px[p]) * 29 + Int32(px[p + 1]) * 150 + Int32(px[p + 2]) * 77) >> 8
                            p += 4
                        }
                        out[y * nb + b] = sum
                        lo = min(lo, sum); hi = max(hi, sum)
                    }
                    informative[y] = hi - lo > flat
                }
            }
        }
        for y in 1..<h where informative[y] {
            var d: Int32 = 0
            for b in 0..<nb { d += abs(bins[y * nb + b] - bins[(y - 1) * nb + b]) }
            edge[y] = d > tolerance * 2
        }
        return Profile(bins: bins, informative: informative, edge: edge)
    }

    @inline(__always)
    private func rowDistance(_ a: Profile, _ ya: Int, _ b: Profile, _ yb: Int) -> Int32 {
        let nb = binCount
        var d: Int32 = 0
        let ia = ya * nb, ib = yb * nb
        for k in 0..<nb {
            d += abs(a.bins[ia + k] - b.bins[ib + k])
            if d > tolerance { return d }
        }
        return d
    }

    /// Rows at the top and bottom that stayed put while the middle moved (sticky header / footer).
    /// Oversized bands are harmless (content keeps passing through the middle, and the last frame's
    /// bottom is appended at the end), undersized ones duplicate bars, so whole static runs are used.
    private func staticBands(_ a: Profile, _ b: Profile, height h: Int) -> (Int, Int) {
        let cap = h * 7 / 20
        var top = 0
        while top < cap, rowDistance(a, top, b, top) <= tolerance { top += 1 }
        var bottom = 0
        while bottom < cap, rowDistance(a, h - 1 - bottom, b, h - 1 - bottom) <= tolerance { bottom += 1 }
        return (top, bottom)
    }

    /// Shift d such that cur row i shows what ref row i + d showed (d > 0: scrolled down).
    private func findShift(ref: Profile, cur: Profile, height h: Int, top: Int, bottom: Int) -> Int? {
        let lo = top, hi = h - bottom
        let content = hi - lo
        let minOverlap = max(12, content / 8)
        guard content > minOverlap * 2 else { return nil }

        var candidates = (lo..<hi).filter { cur.edge[$0] }
        if candidates.count < 8 { candidates = (lo..<hi).filter { cur.informative[$0] } }
        guard candidates.count >= 6 else { return nil }
        let stride = max(1, candidates.count / 96)
        let anchors = Swift.stride(from: 0, to: candidates.count, by: stride).map { candidates[$0] }

        var best: (d: Int, score: Double, n: Int)?
        let maxShift = content - minOverlap
        for d in -maxShift...maxShift {
            var n = 0, m = 0
            for i in anchors {
                let j = i + d
                guard j >= lo, j < hi else { continue }
                n += 1
                if rowDistance(ref, j, cur, i) <= tolerance { m += 1 }
            }
            guard n >= 6 else { continue }
            let score = Double(m) / Double(n)
            guard score >= 0.85 else { continue }
            if let b = best {
                if score > b.score + 0.001 || (abs(score - b.score) <= 0.001 && abs(d) < abs(b.d)) { best = (d, score, n) }
            } else {
                best = (d, score, n)
            }
        }
        guard let b = best else { return nil }

        // Verify on every informative overlapping row, not just the anchors.
        var n = 0, m = 0
        for i in lo..<hi where cur.informative[i] {
            let j = i + b.d
            guard j >= lo, j < hi else { continue }
            n += 1
            if rowDistance(ref, j, cur, i) <= tolerance { m += 1 }
        }
        guard n >= 6, Double(m) >= 0.8 * Double(n) else { return nil }
        return b.d
    }

    // MARK: Image

    static func image(_ bgra: [UInt8], width: Int, height: Int) -> CGImage? {
        guard width > 0, height > 0, let cs = CGColorSpace(name: CGColorSpace.sRGB),
              let provider = CGDataProvider(data: Data(bgra) as CFData) else { return nil }
        let info = CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue
        return CGImage(width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: width * 4,
                       space: cs, bitmapInfo: CGBitmapInfo(rawValue: info),
                       provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent)
    }

    /// Tightly packed BGRA pixels of a CGImage (for tests and still images).
    static func frame(from image: CGImage) -> Frame? {
        let w = image.width, h = image.height
        guard let cs = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        var px = [UInt8](repeating: 0, count: w * h * 4)
        let info = CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue
        let ok = px.withUnsafeMutableBytes { raw -> Bool in
            guard let ctx = CGContext(data: raw.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                                      space: cs, bitmapInfo: info) else { return false }
            ctx.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
            return true
        }
        return ok ? Frame(pixels: px, width: w, height: h) : nil
    }
}
