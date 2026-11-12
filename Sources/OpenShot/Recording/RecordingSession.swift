import AppKit
import CoreMedia
import CoreVideo
import ScreenCaptureKit
import SwiftUI

/// Dashed outline around a region being recorded or scroll-captured. Click-through.
final class RegionBorderWindow: NSWindow {
    init(cocoaRect: CGRect, color: NSColor) {
        let frame = cocoaRect.insetBy(dx: -3, dy: -3)
        super.init(contentRect: frame, styleMask: .borderless, backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        ignoresMouseEvents = true
        level = .statusBar
        isReleasedWhenClosed = false
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        contentView = BorderView(color: color)
    }

    private final class BorderView: NSView {
        let color: NSColor
        init(color: NSColor) { self.color = color; super.init(frame: .zero) }
        required init?(coder: NSCoder) { fatalError() }
        override func draw(_ dirtyRect: NSRect) {
            let p = NSBezierPath(rect: bounds.insetBy(dx: 1.5, dy: 1.5))
            p.lineWidth = 2
            p.setLineDash([8, 5], count: 2, phase: 0)
            color.setStroke()
            p.stroke()
        }
    }
}

/// Places a small floating control panel just outside a region (above, else below, else inside the top).
@MainActor
func makeControlPanel<V: View>(_ view: V, near region: CGRect, on screen: NSScreen) -> NSPanel {
    let host = NSHostingView(rootView: view)
    let size = host.fittingSize
    let panel = NSPanel(contentRect: CGRect(origin: .zero, size: size),
                        styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    panel.contentView = host
    panel.isOpaque = false
    panel.backgroundColor = .clear
    panel.hasShadow = true
    panel.level = .statusBar
    panel.hidesOnDeactivate = false
    panel.isReleasedWhenClosed = false
    panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
    let vf = screen.visibleFrame
    var origin = CGPoint(x: region.midX - size.width / 2, y: region.maxY + 10)
    if origin.y + size.height > vf.maxY { origin.y = region.minY - size.height - 10 }
    if origin.y < vf.minY { origin.y = min(region.maxY, vf.maxY) - size.height - 10 }
    origin.x = min(max(origin.x, vf.minX + 8), vf.maxX - size.width - 8)
    panel.setFrameOrigin(origin)
    panel.orderFrontRegardless()
    return panel
}

struct RecordingControls: View {
    let start: Date
    let gif: Bool
    let stop: () -> Void
    let discard: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Circle().fill(.red).frame(width: 9, height: 9)
            TimelineView(.periodic(from: start, by: 1)) { ctx in
                let t = Int(ctx.date.timeIntervalSince(start))
                Text(String(format: "%02d:%02d", t / 60, t % 60)).monospacedDigit()
            }
            Text(gif ? "GIF" : "MP4").font(.caption.bold()).foregroundStyle(.secondary)
            Button(action: stop) { Label("Stop", systemImage: "stop.fill") }
                .buttonStyle(.borderedProminent).tint(.red)
            Button(action: discard) { Image(systemName: "trash") }
                .help("Discard recording")
        }
        .font(.system(size: 13, weight: .medium))
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.regularMaterial, in: Capsule())
    }
}

@MainActor
final class RecordingSession {
    let selection: SelectionResult
    let gif: Bool
    var onFinish: ((CaptureItem?) -> Void)?

    private var recorder: ScreenRecorder?
    private var border: RegionBorderWindow?
    private var controls: NSPanel?
    private var stopping = false
    private lazy var context = CaptureContext.from(selection)
    private var keystrokes: KeystrokeOverlay?
    private var webcam: WebcamOverlay?

    init(selection: SelectionResult, gif: Bool) {
        self.selection = selection
        self.gif = gif
    }

    func start() async throws {
        _ = context
        // Overlays must exist before the content snapshot so the filter can include them.
        await startOverlays()
        do {
            try await startRecorder()
        } catch {
            stopOverlays()
            throw error
        }
    }

    /// Webcam bubble and keystroke HUD. Only for area / full-display recordings:
    /// a single-window recording captures that window alone, so overlays would never show.
    private func startOverlays() async {
        guard selection.windowID == nil, Prefs.recordWebcam || Prefs.recordShowKeystrokes else { return }
        let region = selection.screen.cocoaRect(fromLocal: selection.isFullDisplay
            ? CGRect(origin: .zero, size: selection.screen.frame.size) : selection.rect)
        var ids: Set<CGWindowID> = []
        if Prefs.recordWebcam {
            let w = WebcamOverlay()
            await w.start(region: region)
            if let p = w.panel { ids.insert(CGWindowID(p.windowNumber)) }
            webcam = w
        }
        if Prefs.recordShowKeystrokes {
            let k = KeystrokeOverlay()
            k.start(region: region)
            if let p = k.panel { ids.insert(CGWindowID(p.windowNumber)) }
            keystrokes = k
        }
        ScreenCapture.includedWindowIDs = ids
        // Let the window server put the new windows on screen.
        try? await Task.sleep(for: .milliseconds(250))
    }

    private func stopOverlays() {
        webcam?.stop()
        keystrokes?.stop()
        webcam = nil
        keystrokes = nil
        ScreenCapture.includedWindowIDs = []
    }

    private func startRecorder() async throws {
        let content = try await ScreenCapture.content()
        guard let display = content.displays.first(where: { $0.displayID == selection.displayID }) else {
            throw CaptureError.noDisplay
        }
        let config = SCStreamConfiguration()
        let filter: SCContentFilter
        let pixelSize: CGSize
        if let wid = selection.windowID, let window = content.windows.first(where: { $0.windowID == wid }) {
            filter = SCContentFilter(desktopIndependentWindow: window)
            let s = CGFloat(filter.pointPixelScale)
            pixelSize = CGSize(width: filter.contentRect.width * s, height: filter.contentRect.height * s)
        } else {
            filter = ScreenCapture.displayFilter(display, content: content)
            let s = CGFloat(filter.pointPixelScale)
            let r = selection.isFullDisplay ? CGRect(origin: .zero, size: filter.contentRect.size) : selection.rect
            if !selection.isFullDisplay { config.sourceRect = r }
            pixelSize = CGSize(width: r.width * s, height: r.height * s)
        }
        // H.264 needs even dimensions.
        config.width = max(2, Int(pixelSize.width) & ~1)
        config.height = max(2, Int(pixelSize.height) & ~1)
        let fps = gif ? max(Prefs.gifFPS, 15) : Prefs.recordFPS
        config.minimumFrameInterval = CMTime(value: 1, timescale: CMTimeScale(fps))
        config.showsCursor = Prefs.recordShowCursor
        config.showMouseClicks = Prefs.recordShowClicks
        config.queueDepth = 6
        config.pixelFormat = kCVPixelFormatType_32BGRA
        config.colorSpaceName = CGColorSpace.sRGB
        if !gif {
            config.capturesAudio = Prefs.recordSystemAudio
            config.excludesCurrentProcessAudio = true
            config.captureMicrophone = Prefs.recordMic
        }

        let url: URL
        if gif {
            url = FileManager.default.temporaryDirectory.appendingPathComponent("OpenShot-\(UUID().uuidString).mp4")
        } else {
            url = Naming.newURL(kind: "Recording", context: context, ext: "mp4")
        }

        let rec = ScreenRecorder(url: url)
        try await rec.start(filter: filter, configuration: config)
        recorder = rec
        showUI()
    }

    private func showUI() {
        let screen = selection.screen
        let regionCocoa: CGRect
        if selection.windowID == nil && !selection.isFullDisplay {
            regionCocoa = screen.cocoaRect(fromLocal: selection.rect)
            let b = RegionBorderWindow(cocoaRect: regionCocoa, color: .systemRed)
            b.orderFrontRegardless()
            border = b
        } else {
            regionCocoa = screen.cocoaRect(fromLocal: selection.rect)
        }
        let view = RecordingControls(
            start: Date(), gif: gif,
            stop: { [weak self] in Task { await self?.stop(discard: false) } },
            discard: { [weak self] in Task { await self?.stop(discard: true) } }
        )
        controls = makeControlPanel(view, near: regionCocoa, on: screen)
    }

    private func hideUI() {
        border?.orderOut(nil)
        controls?.orderOut(nil)
        border = nil
        controls = nil
    }

    func stop(discard: Bool) async {
        guard !stopping, let rec = recorder else { return }
        stopping = true
        hideUI()
        stopOverlays()
        do { try await rec.stop() } catch { NSLog("OpenShot: stop error: \(error)") }
        recorder = nil

        if discard {
            try? FileManager.default.removeItem(at: rec.url)
            Toast.show("Recording discarded", symbol: "trash")
            onFinish?(nil)
            return
        }

        var finalURL = rec.url
        let poster = await GIFConverter.posterFrame(rec.url)
        if gif {
            Toast.show("Creating GIF…", symbol: "hourglass", duration: 60)
            let gifURL = Naming.newURL(kind: "GIF", context: context, ext: "gif")
            do {
                try await GIFConverter.convert(video: rec.url, to: gifURL, fps: Prefs.gifFPS, maxWidth: Prefs.gifMaxWidth)
                try? FileManager.default.removeItem(at: rec.url)
                finalURL = gifURL
                Toast.show("GIF saved")
            } catch {
                Toast.show("GIF export failed, kept MP4", symbol: "exclamationmark.triangle")
            }
        } else {
            Toast.show("Recording saved")
        }

        Naming.markOwned(finalURL)
        let item = CaptureItem(image: poster ?? GIFConverter.blankImage(), scale: selection.screen.backingScaleFactor)
        item.context = context
        item.videoURL = finalURL
        onFinish?(item)
    }
}
