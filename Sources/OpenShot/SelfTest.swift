#if SELFTEST
import AppKit
import SwiftUI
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

    /// A light screen with a red box at (300, 340) pt, 420 × 220.
    private static func syntheticScreen(_ screen: NSScreen) -> CGImage {
        let w = Int(screen.frame.width * screen.backingScaleFactor), h = Int(screen.frame.height * screen.backingScaleFactor)
        let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.setFillColor(CGColor(srgbRed: 0.97, green: 0.96, blue: 0.94, alpha: 1)); ctx.fill(CGRect(x: 0, y: 0, width: w, height: h))
        let s = screen.backingScaleFactor
        ctx.setFillColor(CGColor(srgbRed: 0.85, green: 0.25, blue: 0.15, alpha: 1))
        ctx.fill(CGRect(x: 300 * s, y: CGFloat(h) - 560 * s, width: 420 * s, height: 220 * s))
        ctx.setFillColor(CGColor(srgbRed: 0.15, green: 0.35, blue: 0.85, alpha: 1))
        ctx.fill(CGRect(x: 340 * s, y: CGFloat(h) - 420 * s, width: 160 * s, height: 50 * s))
        // A paragraph of dark text on the light background, at (900, 300) pt.
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: false)
        let attrs: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 15 * s), .foregroundColor: NSColor(white: 0.12, alpha: 1)]
        for (i, line) in ["Detect mode finds this paragraph,", "and auto-padding gives it", "an even margin all around."].enumerated() {
            (line as NSString).draw(at: CGPoint(x: 900 * s, y: CGFloat(h) - (300 + 24 * CGFloat(i + 1)) * s), withAttributes: attrs)
        }
        NSGraphicsContext.restoreGraphicsState()
        return ctx.makeImage()!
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
        case "detectpad":
            // --selftest detectpad <outprefix> : synthetic screen, detect mode + auto-padding, hover the box, then +40 pt margin
            guard a.count >= 2, let screen = NSScreen.screens.first else { return }
            let frozen = syntheticScreen(screen)
            let wasOn = Prefs.autoBalancePadding
            UserDefaults.standard.set(true, forKey: "autoBalancePadding")
            defer { UserDefaults.standard.set(wasOn, forKey: "autoBalancePadding") }
            let shots = await SelectionOverlay.renderForTest(screen: screen, frozen: frozen, from: CGPoint(x: 960, y: 335),
                                                             to: CGPoint(x: 960, y: 335), intent: .detect, padSteps: 40)
            if let det = RegionDetector(image: frozen, displaySize: screen.frame.size, screenOrigin: screen.cgFrame.origin, windows: []) {
                for c in det.candidates(at: CGPoint(x: 960, y: 335)) { log("candidate \(c.kind) \(c.rect)") }
            }
            for (n, rep) in shots.enumerated() {
                try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: a[1] + "-\(n).png"))
            }
            log("detectpad rendered \(shots.count)")
        case "editor":
            // --selftest editor <outdir> : editor window + every background fill, canvas snapshots and exports
            guard a.count >= 2, let screen = NSScreen.screens.first else { return }
            let full = syntheticScreen(screen)
            let s = screen.backingScaleFactor
            guard let crop = full.cropping(to: CGRect(x: 240 * s, y: 300 * s, width: 560 * s, height: 320 * s)) else { return }
            let item = CaptureItem(image: crop, scale: s)
            let saved = UserDefaults.standard.data(forKey: "backdrop.v1")
            defer { UserDefaults.standard.set(saved, forKey: "backdrop.v1") }
            EditorWindowController.open(item)
            try? await Task.sleep(for: .milliseconds(500))
            guard let window = NSApp.windows.first(where: { $0.windowController is EditorWindowController }),
                  let model = (window.windowController as? EditorWindowController)?.model, let content = window.contentView else { return }
            func shot(_ name: String) {
                content.layoutSubtreeIfNeeded()
                content.displayIfNeeded()
                if let r = content.bitmapImageRepForCachingDisplay(in: content.bounds) {
                    content.cacheDisplay(in: content.bounds, to: r)
                    try? r.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: a[1] + "/editor-\(name).png"))
                }
                write(model.exportItem().image, a[1] + "/export-\(name).png", scale: s)
            }
            model.showInspector = true
            model.backdrop.enabled = false
            try? await Task.sleep(for: .milliseconds(200)); shot("plain")
            model.toggleBalance()
            model.setBalanceMargin(48)
            try? await Task.sleep(for: .milliseconds(200)); shot("margins48")
            log("balanced: \(model.isBalanced) margin \(model.balanceMargin) size \(model.baseImage.width)x\(model.baseImage.height)")
            for f in Backdrop.Fill.allCases {
                model.backdrop.fill = f
                model.backdrop.enabled = true
                if f == .image { model.backdrop.imagePath = a[1] + "/export-gradient.png" }
                try? await Task.sleep(for: .milliseconds(250))
                shot(f.rawValue)
            }
            model.backdrop.fill = .gradient
            model.backdrop.aspect = .sixteenNine
            model.backdrop.angle = 45
            try? await Task.sleep(for: .milliseconds(200)); shot("gradient-169")
            model.backdrop.aspect = .auto
            model.backdrop.window = true
            model.backdrop.windowTitle = "Safari — Pull requests"
            model.backdrop.gradientStyle = .mesh
            model.backdrop.preset = 11
            try? await Task.sleep(for: .milliseconds(200)); shot("window-mesh")
            model.backdrop.enabled = false      // window frame alone: no background fill
            try? await Task.sleep(for: .milliseconds(200)); shot("window-no-background")
            log("window without background active: \(model.backdrop.isActive)")
            model.backdrop.enabled = true
            model.backdrop.glass = 20
            model.backdrop.windowAppearance = .dark
            model.backdrop.lightsOnRight = true
            model.backdrop.gradientStyle = .radial
            try? await Task.sleep(for: .milliseconds(200)); shot("glass-dark-radial")
            let px = s
            model.annotations = [
                Annotation(kind: .spotlight, start: CGPoint(x: 60 * px, y: 40 * px), end: CGPoint(x: 260 * px, y: 120 * px),
                           color: .systemRed, width: 4 * px, fontSize: 24 * px),
                Annotation(kind: .magnifier, start: CGPoint(x: 420 * px, y: 200 * px), end: CGPoint(x: 480 * px, y: 200 * px),
                           color: .systemOrange, width: 4 * px, fontSize: 24 * px),
                Annotation(kind: .callout, start: CGPoint(x: 280 * px, y: 50 * px), color: .systemBlue,
                           width: 4 * px, fontSize: 24 * px, text: "Look here"),
            ]
            try? await Task.sleep(for: .milliseconds(200)); shot("annotations")
            let panel = NSHostingView(rootView: EditorInspector(model: model).frame(width: 260).padding(14)
                .background(Color(nsColor: .windowBackgroundColor)))
            panel.frame = CGRect(origin: .zero, size: panel.fittingSize)
            panel.layoutSubtreeIfNeeded()
            if let r = panel.bitmapImageRepForCachingDisplay(in: panel.bounds) {
                panel.cacheDisplay(in: panel.bounds, to: r)
                try? r.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: a[1] + "/sidebar-lower.png"))
            }
            log("editor rendered")
            window.close()
        default:
            log("unknown selftest")
        }
    }
}
#endif
