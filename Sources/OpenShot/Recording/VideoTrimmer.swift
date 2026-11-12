import AppKit
import AVFoundation
import AVKit

/// Simple video trimmer built on AVPlayerView's trimming UI. Exports "<name> (Trimmed).<ext>" next to the original.
@MainActor
final class VideoTrimmerController: NSWindowController, NSWindowDelegate {
    private static var controllers: [VideoTrimmerController] = []
    let url: URL
    private let playerView = AVPlayerView()

    static func open(_ url: URL) {
        guard ["mp4", "mov", "m4v"].contains(url.pathExtension.lowercased()) else {
            NSWorkspace.shared.open(url)   // GIFs etc.
            return
        }
        let c = VideoTrimmerController(url: url)
        controllers.append(c)
        NSApp.activate()
        c.showWindow(nil)
        c.window?.makeKeyAndOrderFront(nil)
        c.beginTrimming()
    }

    init(url: URL) {
        self.url = url
        let window = NSWindow(contentRect: CGRect(x: 0, y: 0, width: 960, height: 600),
                              styleMask: [.titled, .closable, .resizable, .miniaturizable],
                              backing: .buffered, defer: false)
        super.init(window: window)
        window.title = "Trim — \(url.lastPathComponent)"
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.minSize = CGSize(width: 560, height: 360)
        playerView.player = AVPlayer(url: url)
        playerView.controlsStyle = .inline
        playerView.showsSharingServiceButton = true
        window.contentView = playerView
        window.center()
    }

    required init?(coder: NSCoder) { fatalError() }

    func windowWillClose(_ notification: Notification) {
        playerView.player?.pause()
        Self.controllers.removeAll { $0 === self }
    }

    private func beginTrimming() {
        // The player item needs a moment to become ready before trimming is allowed.
        Task { @MainActor in
            for _ in 0..<50 where !playerView.canBeginTrimming {
                try? await Task.sleep(for: .milliseconds(100))
            }
            guard playerView.canBeginTrimming else { return }
            playerView.beginTrimming { [weak self] result in
                Task { @MainActor in
                    guard let self else { return }
                    if result == .okButton {
                        await self.export()
                    } else {
                        self.close()
                    }
                }
            }
        }
    }

    private func export() async {
        guard let item = playerView.player?.currentItem else { return }
        let asset = AVURLAsset(url: url)
        let duration = (try? await asset.load(.duration)) ?? item.duration
        let start = item.reversePlaybackEndTime.isValid ? item.reversePlaybackEndTime : .zero
        let end = item.forwardPlaybackEndTime.isValid ? item.forwardPlaybackEndTime : duration
        guard CMTimeCompare(end, start) > 0 else { close(); return }

        guard let session = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetHighestQuality) else {
            Toast.show("Trim failed", symbol: "exclamationmark.triangle")
            return
        }
        session.timeRange = CMTimeRange(start: start, end: end)
        let ext = url.pathExtension.lowercased()
        let out = ImageFiles.uniqueURL(in: url.deletingLastPathComponent(),
                                       base: url.deletingPathExtension().lastPathComponent + " (Trimmed)",
                                       ext: ext == "mov" ? "mov" : "mp4")
        Toast.show("Exporting trimmed video…", symbol: "hourglass", duration: 60)
        do {
            try await session.export(to: out, as: ext == "mov" ? .mov : .mp4)
            Naming.markOwned(out)
            Toast.show("Trimmed video saved", symbol: "scissors")
            NSWorkspace.shared.activateFileViewerSelecting([out])
            close()
        } catch {
            NSLog("OpenShot: trim export failed: \(error)")
            Toast.show("Trim failed: \(error.localizedDescription)", symbol: "exclamationmark.triangle", duration: 3)
        }
    }
}
