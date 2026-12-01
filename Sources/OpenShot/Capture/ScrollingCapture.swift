import AppKit
import ApplicationServices
import CoreMedia
import ScreenCaptureKit
import SwiftUI

/// Streams a display region at up to 30 fps as tightly packed BGRA frames.
final class RegionFrameStream: NSObject, SCStreamOutput, SCStreamDelegate {
    private var stream: SCStream?
    private let queue = DispatchQueue(label: "app.openshot.scroll.frames")
    var onFrame: ((ScrollStitcher.Frame) -> Void)?
    var onError: ((Error) -> Void)?

    @MainActor
    func start(displayID: CGDirectDisplayID, rect: CGRect) async throws {
        let content = try await ScreenCapture.content()
        guard let display = content.displays.first(where: { $0.displayID == displayID }) else { throw CaptureError.noDisplay }
        let filter = ScreenCapture.displayFilter(display, content: content)
        let scale = CGFloat(filter.pointPixelScale)
        let config = SCStreamConfiguration()
        config.sourceRect = rect
        config.width = max(1, Int((rect.width * scale).rounded()))
        config.height = max(1, Int((rect.height * scale).rounded()))
        config.pixelFormat = kCVPixelFormatType_32BGRA
        config.colorSpaceName = CGColorSpace.sRGB
        config.minimumFrameInterval = CMTime(value: 1, timescale: 30)
        config.queueDepth = 4
        config.showsCursor = false
        config.captureResolution = .best
        let s = SCStream(filter: filter, configuration: config, delegate: self)
        try s.addStreamOutput(self, type: .screen, sampleHandlerQueue: queue)
        try await s.startCapture()
        stream = s
    }

    func stop() {
        let s = stream
        stream = nil
        Task { try? await s?.stopCapture() }
    }

    func stream(_ stream: SCStream, didOutputSampleBuffer sampleBuffer: CMSampleBuffer, of type: SCStreamOutputType) {
        guard type == .screen, sampleBuffer.isValid,
              let attachments = CMSampleBufferGetSampleAttachmentsArray(sampleBuffer, createIfNecessary: false) as? [[SCStreamFrameInfo: Any]],
              let raw = attachments.first?[.status] as? Int, SCFrameStatus(rawValue: raw) == .complete,
              let pb = sampleBuffer.imageBuffer else { return }
        CVPixelBufferLockBaseAddress(pb, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(pb, .readOnly) }
        guard let base = CVPixelBufferGetBaseAddress(pb) else { return }
        let w = CVPixelBufferGetWidth(pb), h = CVPixelBufferGetHeight(pb), bpr = CVPixelBufferGetBytesPerRow(pb)
        var px = [UInt8](repeating: 0, count: w * h * 4)
        px.withUnsafeMutableBytes { dst in
            for y in 0..<h {
                memcpy(dst.baseAddress! + y * w * 4, base + y * bpr, w * 4)
            }
        }
        onFrame?(ScrollStitcher.Frame(pixels: px, width: w, height: h))
    }

    func stream(_ stream: SCStream, didStopWithError error: Error) {
        onError?(error)
    }
}

@MainActor
final class ScrollingCaptureSession: ObservableObject {
    @Published var heightPoints = 0
    @Published var autoScroll = false
    @Published var lostSync = false
    @Published var preview: CGImage?

    private let selection: SelectionResult
    private let stitcher = ScrollStitcher()
    private let work = DispatchQueue(label: "app.openshot.scroll.stitch")
    private let stream = RegionFrameStream()
    private var continuation: CheckedContinuation<CGImage?, Never>?
    private var border: RegionBorderWindow?
    private var panel: NSPanel?
    private var previewPanel: NSPanel?
    private var scrollTimer: Timer?
    private var lastGrowth = Date()
    private var autoScrollStarted = Date()

    // Touched only on `work`.
    nonisolated(unsafe) private var processing = false
    nonisolated(unsafe) private var lastPreview = Date.distantPast

    init(selection: SelectionResult) {
        self.selection = selection
    }

    func run() async -> CGImage? {
        showUI()
        // Esc cancels the scrolling capture, whichever app has focus (the list being scrolled usually does).
        let esc = HotKeyManager.shared.claimEscape { [weak self] in self?.finish(keep: false) }
        defer { HotKeyManager.shared.releaseEscape(esc) }
        let scale = selection.screen.backingScaleFactor
        stream.onFrame = { [weak self] frame in self?.process(frame, scale: scale) }
        stream.onError = { error in NSLog("OpenShot: scrolling stream stopped: \(error)") }
        do {
            try await stream.start(displayID: selection.displayID, rect: selection.rect)
        } catch {
            hideUI()
            Toast.show("Couldn't start scrolling capture", symbol: "exclamationmark.triangle", duration: 2.5)
            return nil
        }
        return await withCheckedContinuation { (cont: CheckedContinuation<CGImage?, Never>) in
            continuation = cont
        }
    }

    /// Called on the stream queue. Frames that arrive while the previous one is still being matched are dropped.
    nonisolated private func process(_ frame: ScrollStitcher.Frame, scale: CGFloat) {
        work.async { [weak self] in
            guard let self, !self.processing else { return }
            self.processing = true
            defer { self.processing = false }
            let grew = self.stitcher.add(frame)
            let points = Int(CGFloat(self.stitcher.height) / max(1, scale))
            let lost = self.stitcher.lostSync
            var image: CGImage?
            if grew || Date().timeIntervalSince(self.lastPreview) > 0.5, Date().timeIntervalSince(self.lastPreview) > 0.15 {
                image = self.stitcher.makePreview()
                self.lastPreview = Date()
            }
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    if grew { self.lastGrowth = Date() }
                    self.heightPoints = points
                    self.lostSync = lost
                    if let image { self.preview = image }
                }
            }
        }
    }

    func finish(keep: Bool) {
        guard continuation != nil else { return }
        stopAutoScroll()
        stream.stop()
        hideUI()
        work.async { [weak self] in
            guard let self else { return }
            let image = keep ? self.stitcher.makeImage() : nil
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    let cont = self.continuation
                    self.continuation = nil
                    cont?.resume(returning: image)
                }
            }
        }
    }

    // MARK: Auto-scroll

    func toggleAutoScroll() {
        if autoScroll { stopAutoScroll(); return }
        let opts = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
        guard AXIsProcessTrustedWithOptions(opts) else {
            Toast.show("Allow OpenShot-Y in Accessibility settings to auto-scroll", symbol: "hand.raised")
            return
        }
        autoScroll = true
        lastGrowth = Date()
        autoScrollStarted = Date()
        CGWarpMouseCursorPosition(regionCenterCG)
        scrollTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.autoScrollTick() }
        }
    }

    private func stopAutoScroll() {
        scrollTimer?.invalidate()
        scrollTimer = nil
        autoScroll = false
    }

    private func autoScrollTick() {
        // Reached the end: nothing new for a while.
        if Date().timeIntervalSince(lastGrowth) > 1.5, Date().timeIntervalSince(autoScrollStarted) > 1.5 {
            finish(keep: true)
            return
        }
        guard !lostSync else { return }   // let the matcher catch up
        let step = Int32(max(20, selection.rect.height * 0.22))
        guard let event = CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 1,
                                  wheel1: -step, wheel2: 0, wheel3: 0) else { return }
        event.location = regionCenterCG
        event.post(tap: .cghidEventTap)
    }

    private var regionCenterCG: CGPoint {
        let cg = selection.screen.cgFrame
        return CGPoint(x: cg.minX + selection.rect.midX, y: cg.minY + selection.rect.midY)
    }

    // MARK: UI

    private func showUI() {
        let region = selection.screen.cocoaRect(fromLocal: selection.rect)
        let b = RegionBorderWindow(cocoaRect: region, color: .systemBlue)
        b.orderFrontRegardless()
        border = b
        panel = makeControlPanel(ScrollControls(session: self), near: region, on: selection.screen)
        previewPanel = makePreviewPanel(near: region)
    }

    private func hideUI() {
        border?.orderOut(nil)
        panel?.orderOut(nil)
        previewPanel?.orderOut(nil)
        border = nil
        panel = nil
        previewPanel = nil
    }

    /// A slim live preview of the stitched page beside the region (right side, else left; hidden if no room).
    private func makePreviewPanel(near region: CGRect) -> NSPanel? {
        let vf = selection.screen.visibleFrame
        let width: CGFloat = 132
        let height = min(region.height, vf.height - 40, 520)
        var x = region.maxX + 14
        if x + width > vf.maxX { x = region.minX - 14 - width }
        guard x >= vf.minX else { return nil }
        let y = max(vf.minY + 10, min(region.maxY - height, vf.maxY - height))
        let host = NSHostingView(rootView: ScrollPreview(session: self).frame(width: width, height: height))
        let p = NSPanel(contentRect: CGRect(x: x, y: y, width: width, height: height),
                        styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        p.contentView = host
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = true
        p.level = .statusBar
        p.ignoresMouseEvents = true
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        p.orderFrontRegardless()
        return p
    }
}

struct ScrollPreview: View {
    @ObservedObject var session: ScrollingCaptureSession

    var body: some View {
        VStack(spacing: 0) {
            if let img = session.preview {
                Image(decorative: img, scale: 1)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            } else {
                Spacer()
            }
        }
        .padding(6)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.primary.opacity(0.1)))
    }
}

struct ScrollControls: View {
    @ObservedObject var session: ScrollingCaptureSession

    var body: some View {
        HStack(spacing: 10) {
            HStack(spacing: 8) {
                if session.lostSync {
                    Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
                    Text("Too fast. Scroll back up a little").foregroundStyle(.orange)
                } else {
                    Image(systemName: "arrow.down.doc").foregroundStyle(.blue)
                    Text("Scroll up or down · \(session.heightPoints) pt").monospacedDigit()
                }
            }
            .frame(width: 250, alignment: .leading)
            Toggle("Auto", isOn: Binding(get: { session.autoScroll }, set: { _ in session.toggleAutoScroll() }))
                .toggleStyle(.switch).controlSize(.mini)
            Button("Cancel") { session.finish(keep: false) }
            Button("Done") { session.finish(keep: true) }.buttonStyle(.borderedProminent)
        }
        .font(.system(size: 13, weight: .medium))
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.regularMaterial, in: Capsule())
    }
}
