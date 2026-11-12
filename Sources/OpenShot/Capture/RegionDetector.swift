import AppKit
import ApplicationServices

/// A region Detect mode can suggest under the pointer.
struct DetectCandidate: Equatable {
    let rect: CGRect            // display-local points, top-left origin
    let kind: String            // "Line", "Paragraph", "Button", "Window", …
    var windowID: CGWindowID?   // set for whole-window suggestions (captured as a window)
}

/// Finds what could be captured around a point, from small to large, using the screen image only
/// (plus accessibility elements when OpenShot is trusted). Built once per display per overlay; every
/// method may be called off the main thread, one call at a time.
final class RegionDetector {
    struct Window {
        let id: CGWindowID
        let rect: CGRect        // display-local points
        let pid: pid_t
    }

    private let size: CGSize                 // display size in points
    private let windows: [Window]            // front to back
    private let screenOrigin: CGPoint        // display origin in global CG coordinates (for accessibility)
    private let pxPerPt: CGFloat
    private let pixels: [UInt8]              // RGBA of the whole display image
    private let imageWidth: Int, imageHeight: Int

    /// Gaps (in 2-pt grid cells, horizontal × vertical) bridged at each level. Text runs sideways, so small
    /// levels join words on a line but not the lines above and below; larger levels join lines, then blocks.
    private static let cellPoints: CGFloat = 2
    private static let levels: [(rx: Int, ry: Int, kind: String)] = [
        (2, 0, "Word"), (5, 0, "Line"), (8, 3, "Paragraph"), (12, 6, "Section"), (24, 14, "Panel"),
    ]

    private struct Grid {
        let origin: CGPoint      // points
        let cols: Int, rows: Int
        let ink: [UInt8]         // cell has visible structure
        let mean: [Int32]        // mean luminance per cell
        var labels: [[Int32]]    // per level, per cell
        var boxes: [[(minX: Int, minY: Int, maxX: Int, maxY: Int)]]   // per level, per label (index = label)
    }
    private var grids: [CGWindowID: Grid] = [:]   // 0 = desktop / no window

    init?(image: CGImage, displaySize: CGSize, screenOrigin: CGPoint, windows: [Window]) {
        let w = image.width, h = image.height
        guard w > 0, h > 0, let cs = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        var px = [UInt8](repeating: 0, count: w * h * 4)
        let ok = px.withUnsafeMutableBytes { raw -> Bool in
            guard let ctx = CGContext(data: raw.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: cs,
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
            ctx.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
            return true
        }
        guard ok else { return nil }
        self.pixels = px
        self.imageWidth = w
        self.imageHeight = h
        self.size = displaySize
        self.pxPerPt = CGFloat(w) / displaySize.width
        self.windows = windows
        self.screenOrigin = screenOrigin
    }

    /// Suggestions containing `p`, smallest first, without near-duplicates.
    func candidates(at p: CGPoint) -> [DetectCandidate] {
        let bounds = CGRect(origin: .zero, size: size)
        let window = windows.first { $0.rect.contains(p) }
        let container = (window?.rect ?? bounds).intersection(bounds)
        var out: [DetectCandidate] = []

        // 1. Content blocks at increasing gap sizes.
        let key = window?.id ?? 0
        if grids[key] == nil { grids[key] = buildGrid(container) }
        if let g = grids[key] {
            let cx = Int((p.x - g.origin.x) / Self.cellPoints), cy = Int((p.y - g.origin.y) / Self.cellPoints)
            if cx >= 0, cy >= 0, cx < g.cols, cy < g.rows {
                var smallest: (minX: Int, minY: Int, maxX: Int, maxY: Int)?
                for (i, level) in Self.levels.enumerated() {
                    let label = Int(g.labels[i][cy * g.cols + cx])
                    guard label > 0 else { continue }
                    let b = g.boxes[i][label]
                    let c = Self.cellPoints
                    let r = CGRect(x: g.origin.x + CGFloat(b.minX) * c, y: g.origin.y + CGFloat(b.minY) * c,
                                   width: CGFloat(b.maxX - b.minX + 1) * c, height: CGFloat(b.maxY - b.minY + 1) * c)
                    let margin: CGFloat = level.ry == 0 ? 3 : 6
                    out.append(DetectCandidate(rect: r.insetBy(dx: -margin, dy: -margin).intersection(container).integral, kind: level.kind))
                    if smallest == nil, i <= 2 { smallest = b }
                }
                // Boxes (cards, panels, sidebars): the background surrounding the content, grown outwards.
                var box = smallest ?? (cx, cy, cx, cy)
                for _ in 0..<4 {
                    guard let next = enclosingBox(g, around: box) else { break }
                    let c = Self.cellPoints
                    let r = CGRect(x: g.origin.x + CGFloat(next.minX) * c, y: g.origin.y + CGFloat(next.minY) * c,
                                   width: CGFloat(next.maxX - next.minX + 1) * c, height: CGFloat(next.maxY - next.minY + 1) * c)
                    out.append(DetectCandidate(rect: r.intersection(container).integral, kind: "Box"))
                    box = next
                }
            }
        }

        // 2. Real UI elements, when accessibility is available.
        if let window, AXIsProcessTrusted() { out += accessibilityCandidates(at: p, pid: window.pid, container: container) }

        // 3. The window and the display.
        if let window { out.append(DetectCandidate(rect: container, kind: "Window", windowID: window.id)) }
        out.append(DetectCandidate(rect: bounds, kind: "Display"))
        return Self.dedupe(out.filter { $0.rect.width >= 12 && $0.rect.height >= 8 && $0.rect.contains(p) })
    }

    private static func dedupe(_ list: [DetectCandidate]) -> [DetectCandidate] {
        let sorted = list.enumerated().sorted { a, b in
            let aa = a.element.rect.width * a.element.rect.height, bb = b.element.rect.width * b.element.rect.height
            return aa == bb ? a.offset < b.offset : aa < bb
        }.map(\.element)
        var out: [DetectCandidate] = []
        for c in sorted {
            if let last = out.last {
                let inter = last.rect.intersection(c.rect)
                let iou = (inter.width * inter.height) / (c.rect.width * c.rect.height + last.rect.width * last.rect.height - inter.width * inter.height)
                if iou > 0.86 {
                    // Keep the more meaningful name (window over panel, a real element over a guessed block).
                    if last.kind == "Word" || c.windowID != nil || c.kind == "Display" || !levels.contains(where: { $0.kind == c.kind }) { out[out.count - 1] = c }
                    continue
                }
            }
            out.append(c)
        }
        return out
    }

    // MARK: Image analysis

    /// Marks cells with visible structure, then labels connected content at each gap size.
    private func buildGrid(_ container: CGRect) -> Grid? {
        let c = Self.cellPoints
        let cols = Int(container.width / c), rows = Int(container.height / c)
        guard cols > 2, rows > 2 else { return nil }
        let cellPx = max(1, Int((c * pxPerPt).rounded()))
        let ox = Int(container.minX * pxPerPt), oy = Int(container.minY * pxPerPt)

        // Ink: luminance range inside the cell, or a step to the cell on the left / above (catches edges between flat areas).
        var ink = [UInt8](repeating: 0, count: cols * rows)
        var mean = [Int32](repeating: 0, count: cols * rows)
        pixels.withUnsafeBufferPointer { px in
            for gy in 0..<rows {
                for gx in 0..<cols {
                    var lo: Int32 = 255, hi: Int32 = 0, sum: Int32 = 0, n: Int32 = 0
                    let x0 = ox + gx * cellPx, y0 = oy + gy * cellPx
                    for y in y0..<min(y0 + cellPx, imageHeight) {
                        var i = (y * imageWidth + x0) * 4
                        for _ in x0..<min(x0 + cellPx, imageWidth) {
                            let l = (Int32(px[i]) * 77 + Int32(px[i + 1]) * 150 + Int32(px[i + 2]) * 29) >> 8
                            lo = min(lo, l); hi = max(hi, l); sum += l; n += 1
                            i += 4
                        }
                    }
                    let k = gy * cols + gx
                    mean[k] = n > 0 ? sum / n : 0
                    if hi - lo > 28 { ink[k] = 1 }
                }
            }
        }
        for gy in 0..<rows {
            for gx in 0..<cols where ink[gy * cols + gx] == 0 {
                let k = gy * cols + gx
                if gx > 0, abs(mean[k] - mean[k - 1]) > 22 { ink[k] = 1 }
                if gy > 0, abs(mean[k] - mean[k - cols]) > 22 { ink[k] = 1 }
            }
        }

        // Integral image of ink, for fast "any ink within radius r" dilation.
        let iw = cols + 1
        var integral = [Int32](repeating: 0, count: iw * (rows + 1))
        for y in 0..<rows {
            var run: Int32 = 0
            for x in 0..<cols {
                run += Int32(ink[y * cols + x])
                integral[(y + 1) * iw + x + 1] = integral[y * iw + x + 1] + run
            }
        }

        var allLabels: [[Int32]] = []
        var allBoxes: [[(minX: Int, minY: Int, maxX: Int, maxY: Int)]] = []
        for level in Self.levels {
            let rx = level.rx, ry = level.ry
            var dil = [UInt8](repeating: 0, count: cols * rows)
            for y in 0..<rows {
                let y0 = max(0, y - ry), y1 = min(rows, y + ry + 1)
                for x in 0..<cols {
                    let x0 = max(0, x - rx), x1 = min(cols, x + rx + 1)
                    let s = integral[y1 * iw + x1] - integral[y0 * iw + x1] - integral[y1 * iw + x0] + integral[y0 * iw + x0]
                    if s > 0 { dil[y * cols + x] = 1 }
                }
            }
            var labels = [Int32](repeating: 0, count: cols * rows)
            var boxes: [(minX: Int, minY: Int, maxX: Int, maxY: Int)] = [(0, 0, 0, 0)]
            var stack: [Int] = []
            for start in 0..<(cols * rows) where dil[start] == 1 && labels[start] == 0 {
                let label = Int32(boxes.count)
                var box = (minX: Int.max, minY: Int.max, maxX: Int.min, maxY: Int.min)
                labels[start] = label
                stack.append(start)
                while let k = stack.popLast() {
                    let x = k % cols, y = k / cols
                    if ink[k] == 1 {   // the box hugs real content, not the dilation halo
                        box.minX = min(box.minX, x); box.maxX = max(box.maxX, x)
                        box.minY = min(box.minY, y); box.maxY = max(box.maxY, y)
                    }
                    if x > 0, dil[k - 1] == 1, labels[k - 1] == 0 { labels[k - 1] = label; stack.append(k - 1) }
                    if x < cols - 1, dil[k + 1] == 1, labels[k + 1] == 0 { labels[k + 1] = label; stack.append(k + 1) }
                    if y > 0, dil[k - cols] == 1, labels[k - cols] == 0 { labels[k - cols] = label; stack.append(k - cols) }
                    if y < rows - 1, dil[k + cols] == 1, labels[k + cols] == 0 { labels[k + cols] = label; stack.append(k + cols) }
                }
                boxes.append(box.minX == Int.max ? (0, 0, 0, 0) : box)
            }
            allLabels.append(labels)
            allBoxes.append(boxes)
        }
        return Grid(origin: CGPoint(x: CGFloat(ox) / pxPerPt, y: CGFloat(oy) / pxPerPt), cols: cols, rows: rows,
                    ink: ink, mean: mean, labels: allLabels, boxes: allBoxes)
    }

    /// The region of uniform background just outside `box`, bounded by edges or a change of color.
    /// Returns nil when it is not meaningfully bigger than `box` or leaks to the whole container.
    private func enclosingBox(_ g: Grid, around box: (minX: Int, minY: Int, maxX: Int, maxY: Int)) -> (minX: Int, minY: Int, maxX: Int, maxY: Int)? {
        let cols = g.cols, rows = g.rows
        // Most common background on the ring of cells just outside the box.
        var counts: [Int32: Int] = [:]
        var seeds: [Int] = []
        let x0 = max(0, box.minX - 2), x1 = min(cols - 1, box.maxX + 2), y0 = max(0, box.minY - 2), y1 = min(rows - 1, box.maxY + 2)
        func ring(_ x: Int, _ y: Int) {
            let k = y * cols + x
            guard g.ink[k] == 0 else { return }
            counts[g.mean[k] / 3, default: 0] += 1
            seeds.append(k)
        }
        for x in x0...x1 { ring(x, y0); ring(x, y1) }
        for y in y0...y1 { ring(x0, y); ring(x1, y) }
        guard let bg = counts.max(by: { $0.value < $1.value })?.key else { return nil }
        let target = bg * 3 + 1

        var seen = [Bool](repeating: false, count: cols * rows)
        var stack = seeds.filter { abs(g.mean[$0] - target) <= 4 }
        stack.forEach { seen[$0] = true }
        var b = (minX: box.minX, minY: box.minY, maxX: box.maxX, maxY: box.maxY)
        var touchesAllEdges = (l: false, r: false, t: false, bm: false)
        while let k = stack.popLast() {
            let x = k % cols, y = k / cols
            b.minX = min(b.minX, x); b.maxX = max(b.maxX, x); b.minY = min(b.minY, y); b.maxY = max(b.maxY, y)
            if x == 0 { touchesAllEdges.l = true }; if x == cols - 1 { touchesAllEdges.r = true }
            if y == 0 { touchesAllEdges.t = true }; if y == rows - 1 { touchesAllEdges.bm = true }
            for n in [x > 0 ? k - 1 : -1, x < cols - 1 ? k + 1 : -1, y > 0 ? k - cols : -1, y < rows - 1 ? k + cols : -1] where n >= 0 {
                if !seen[n], g.ink[n] == 0, abs(g.mean[n] - target) <= 4, abs(g.mean[n] - g.mean[k]) <= 2 {
                    seen[n] = true
                    stack.append(n)
                }
            }
        }
        if touchesAllEdges.l && touchesAllEdges.r && touchesAllEdges.t && touchesAllEdges.bm { return nil }   // that's the whole window
        let oldArea = (box.maxX - box.minX + 1) * (box.maxY - box.minY + 1)
        let newArea = (b.maxX - b.minX + 1) * (b.maxY - b.minY + 1)
        guard newArea > oldArea * 23 / 20 else { return nil }
        return b
    }

    // MARK: Accessibility

    private func accessibilityCandidates(at p: CGPoint, pid: pid_t, container: CGRect) -> [DetectCandidate] {
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, 0.08)
        var element: AXUIElement?
        let g = CGPoint(x: p.x + screenOrigin.x, y: p.y + screenOrigin.y)
        guard AXUIElementCopyElementAtPosition(app, Float(g.x), Float(g.y), &element) == .success, var current = element else { return [] }
        var out: [DetectCandidate] = []
        for _ in 0..<12 {
            let role = Self.string(current, kAXRoleAttribute) ?? ""
            if role == kAXWindowRole as String || role == kAXApplicationRole as String { break }
            if let frame = Self.frame(current) {
                let local = frame.offsetBy(dx: -screenOrigin.x, dy: -screenOrigin.y).intersection(container)
                if !local.isNull, local.width >= 12, local.height >= 8 {
                    let name = (Self.string(current, kAXRoleDescriptionAttribute) ?? role).capitalizedFirst
                    out.append(DetectCandidate(rect: local.integral, kind: name.isEmpty ? "Element" : name))
                }
            }
            var parent: CFTypeRef?
            guard AXUIElementCopyAttributeValue(current, kAXParentAttribute as CFString, &parent) == .success,
                  let next = parent, CFGetTypeID(next) == AXUIElementGetTypeID() else { break }
            current = next as! AXUIElement
        }
        return out
    }

    private static func string(_ e: AXUIElement, _ attr: String) -> String? {
        var v: CFTypeRef?
        guard AXUIElementCopyAttributeValue(e, attr as CFString, &v) == .success else { return nil }
        return v as? String
    }

    private static func frame(_ e: AXUIElement) -> CGRect? {
        var pos: CFTypeRef?, size: CFTypeRef?
        guard AXUIElementCopyAttributeValue(e, kAXPositionAttribute as CFString, &pos) == .success,
              AXUIElementCopyAttributeValue(e, kAXSizeAttribute as CFString, &size) == .success,
              let pv = pos, let sv = size, CFGetTypeID(pv) == AXValueGetTypeID(), CFGetTypeID(sv) == AXValueGetTypeID() else { return nil }
        var point = CGPoint.zero, sz = CGSize.zero
        AXValueGetValue(pv as! AXValue, .cgPoint, &point)
        AXValueGetValue(sv as! AXValue, .cgSize, &sz)
        return CGRect(origin: point, size: sz)
    }
}

private extension String {
    var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }
}
