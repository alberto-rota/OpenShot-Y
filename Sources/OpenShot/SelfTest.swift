#if SELFTEST
import AppKit
import UniformTypeIdentifiers

/// Test-only entry points, compiled with -DSELFTEST. Never part of a release build.
///   --selftest stream <x> <y> <w> <h> <seconds> <out.png>   (global CG points)
///   --selftest pad <x> <y> <w> <h> <outdir>
@MainActor
enum SelfTest {
    static func runIfRequested() -> Bool {
        let a = CommandLine.arguments
        guard let i = a.firstIndex(of: "--selftest"), a.count > i + 1 else { return false }
        let args = Array(a[(i + 1)...])
        Task { @MainActor in
            await run(args)
            NSApp.terminate(nil)
        }
        return true
    }

    private static func locate(_ x: Double, _ y: Double, _ w: Double, _ h: Double) -> (NSScreen, CGRect)? {
        let global = CGRect(x: x, y: y, width: w, height: h)
        guard let screen = NSScreen.screens.first(where: { $0.cgFrame.intersects(global) }) else { return nil }
        return (screen, global.offsetBy(dx: -screen.cgFrame.minX, dy: -screen.cgFrame.minY))
    }

    private static func write(_ img: CGImage, _ path: String, scale: CGFloat = 1) {
        if let d = ImageFiles.encode(img, type: .png, scale: scale) { try? d.write(to: URL(fileURLWithPath: path)) }
    }

    private static func log(_ s: String) {
        FileHandle.standardError.write((s + "\n").data(using: .utf8)!)
        NSLog("SELFTEST %@", s)
    }

    static func run(_ a: [String]) async {
        log("preflight screen access: \(CGPreflightScreenCaptureAccess())")
        switch a.first {
        case "stream":
            guard a.count >= 7, let (screen, rect) = locate(Double(a[1])!, Double(a[2])!, Double(a[3])!, Double(a[4])!) else { return }
            let stitcher = ScrollStitcher()
            let stream = RegionFrameStream()
            let lock = NSLock()
            var frames = 0, grew = 0, lostEvents = 0
            stream.onFrame = { f in
                lock.lock(); defer { lock.unlock() }
                frames += 1
                if stitcher.add(f) { grew += 1 }
                if stitcher.lostSync { lostEvents += 1 }
            }
            do { try await stream.start(displayID: screen.displayID, rect: rect) } catch { log("stream error \(error)"); return }
            try? await Task.sleep(for: .seconds(Double(a[5])!))
            stream.stop()
            try? await Task.sleep(for: .milliseconds(300))
            lock.lock()
            let img = stitcher.makeImage()
            log("frames=\(frames) grew=\(grew) lostFrames=\(lostEvents) header=\(stitcher.header) footer=\(stitcher.footer) height=\(stitcher.height) width=\(stitcher.width)")
            lock.unlock()
            if let img { write(img, a[6], scale: screen.backingScaleFactor) }
        case "pad":
            guard a.count >= 6, let (screen, rect) = locate(Double(a[1])!, Double(a[2])!, Double(a[3])!, Double(a[4])!) else { return }
            do {
                let (img, scale) = try await ScreenCapture.captureDisplay(screen.displayID, rect: rect, showCursor: false)
                write(img, a[5] + "/raw.png", scale: scale)
                let t = Date()
                switch AutoPadding.balance(img, minPadding: 16 * scale) {
                case .success(let r):
                    log(String(format: "pad ok in %.1f ms: %dx%d -> %dx%d", Date().timeIntervalSince(t) * 1000, img.width, img.height, r.image.width, r.image.height))
                    write(r.image, a[5] + "/padded.png", scale: scale)
                    for size in ExportSize.allCases {
                        let (e, s) = size.apply(r.image, scale: scale, maxWidth: 0)
                        log("export \(size.rawValue): \(e.width)x\(e.height) scale \(s)")
                        write(e, a[5] + "/export-\(size.rawValue).png", scale: s)
                    }
                    let (m, s) = ExportSize.full.apply(r.image, scale: scale, maxWidth: 400)
                    log("export maxWidth 400: \(m.width)x\(m.height) scale \(s)")
                case .failure(let f): log("pad failed: \(f.message)")
                }
            } catch { log("capture error \(error)") }
        case "overlay":
            // --selftest overlay <out.png> : BenQ/second screen if present, drag over a given local rect
            guard a.count >= 6, let screen = NSScreen.screens.last else { return }
            var frozenImage: CGImage?
            if a.count > 6, a[6] == "synthetic" {
                let w = Int(screen.frame.width * screen.backingScaleFactor), h = Int(screen.frame.height * screen.backingScaleFactor)
                let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
                ctx.setFillColor(CGColor(srgbRed: 0.97, green: 0.96, blue: 0.94, alpha: 1)); ctx.fill(CGRect(x: 0, y: 0, width: w, height: h))
                let s = screen.backingScaleFactor
                ctx.setFillColor(CGColor(srgbRed: 0.85, green: 0.25, blue: 0.15, alpha: 1))
                ctx.fill(CGRect(x: 300 * s, y: CGFloat(h) - 560 * s, width: 420 * s, height: 220 * s))   // content box at (300,340) pts, 420x220
                frozenImage = ctx.makeImage()
            } else {
                frozenImage = try? await ScreenCapture.captureDisplay(screen.displayID, rect: nil, showCursor: false).0
            }
            guard let frozen = frozenImage else { log("capture failed"); return }
            let from = CGPoint(x: Double(a[2])!, y: Double(a[3])!), to = CGPoint(x: Double(a[4])!, y: Double(a[5])!)
            let shots = await SelectionOverlay.renderForTest(screen: screen, frozen: frozen, from: from, to: to, padSteps: 40)
            for (n, rep) in shots.enumerated() {
                try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: a[1] + "-\(n).png"))
            }
            log("overlay rendered \(shots.count)")
        case "detect":
            // --selftest detect <outprefix> <x> <y> : real capture of the last screen, hover at local point, then grow 3 sizes
            // Optional 5th argument: a saved frame (a capture of the main display) to make runs repeatable.
            let gp = CGPoint(x: Double(a[2])!, y: Double(a[3])!)   // global CG point
            guard a.count >= 4, let screen = NSScreen.screens.first(where: { $0.cgFrame.contains(gp) }) ?? NSScreen.screens.first else { return }
            var frozenImage: CGImage?
            if a.count >= 5, let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: a[4]) as CFURL, nil) {
                frozenImage = CGImageSourceCreateImageAtIndex(src, 0, nil)
            } else {
                frozenImage = try? await ScreenCapture.captureDisplay(screen.displayID, rect: nil, showCursor: false).0
                if let f = frozenImage { write(f, a[1] + "-frozen.png") }
            }
            guard let frozen = frozenImage else { return }
            let p = CGPoint(x: gp.x - screen.cgFrame.minX, y: gp.y - screen.cgFrame.minY)
            let t = Date()
            let det = RegionDetector(image: frozen, displaySize: screen.frame.size, screenOrigin: screen.cgFrame.origin,
                                     windows: (a.count >= 5 ? [] : ScreenCapture.onScreenWindows()).map { w in
                                         RegionDetector.Window(id: w.id, rect: w.frame.offsetBy(dx: -screen.cgFrame.minX, dy: -screen.cgFrame.minY), pid: w.pid) })
            let list = det?.candidates(at: p) ?? []
            log(String(format: "detector first call %.0f ms", Date().timeIntervalSince(t) * 1000))
            let t2 = Date()
            _ = det?.candidates(at: CGPoint(x: p.x + 40, y: p.y + 10))
            log(String(format: "detector cached call %.1f ms", Date().timeIntervalSince(t2) * 1000))
            for c in list { log("candidate \(c.kind) \(c.rect)") }
            let shots = await SelectionOverlay.renderForTest(screen: screen, frozen: frozen, from: p, to: p, intent: .detect,
                                                             steps: [1, 1, 1, 1], windows: a.count >= 5 ? [] : ScreenCapture.onScreenWindows())
            for (n, rep) in shots.enumerated() {
                try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: a[1] + "-\(n).png"))
            }
        default:
            log("unknown selftest")
        }
    }
}
#endif
