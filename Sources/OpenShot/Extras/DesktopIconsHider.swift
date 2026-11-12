import AppKit
import ScreenCaptureKit

/// Hides desktop icons by covering them with a wallpaper-filled window just above the icon layer.
/// Non-invasive: Finder settings are untouched. Captures explicitly include these windows.
@MainActor
final class DesktopIconsHider {
    static let shared = DesktopIconsHider()
    private var windows: [NSWindow] = []
    private var screenObserver: NSObjectProtocol?

    var isHidden: Bool { !windows.isEmpty }
    var windowIDs: Set<CGWindowID> { Set(windows.map { CGWindowID($0.windowNumber) }) }

    func toggle() { isHidden ? show() : hide() }

    func hide() {
        guard !isHidden else { return }
        buildWindows()
        screenObserver = NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification,
                                                                object: nil, queue: .main) { _ in
            MainActor.assumeIsolated {
                let hider = DesktopIconsHider.shared
                guard hider.isHidden else { return }
                hider.windows.forEach { $0.orderOut(nil) }
                hider.windows.removeAll()
                hider.buildWindows()
            }
        }
    }

    func show() {
        windows.forEach { $0.orderOut(nil) }
        windows.removeAll()
        if let screenObserver { NotificationCenter.default.removeObserver(screenObserver) }
        screenObserver = nil
    }

    private func buildWindows() {
        var needsFallback: [(NSScreen, WallpaperView)] = []
        for screen in NSScreen.screens {
            let w = NSWindow(contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: false)
            w.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) + 1)
            w.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
            w.ignoresMouseEvents = true
            w.isReleasedWhenClosed = false
            w.hasShadow = false
            let view = WallpaperView(frame: CGRect(origin: .zero, size: screen.frame.size))
            if let url = NSWorkspace.shared.desktopImageURL(for: screen),
               !url.hasDirectoryPath,
               let img = NSImage(contentsOf: url) {
                view.image = img
            } else {
                needsFallback.append((screen, view))
            }
            w.contentView = view
            w.setFrame(screen.frame, display: true)
            w.orderFrontRegardless()
            windows.append(w)
        }
        if !needsFallback.isEmpty {
            Task { await Self.captureWallpapers(for: needsFallback) }
        }
    }

    /// Fallback for dynamic / system wallpapers: capture the Dock-owned wallpaper window directly.
    private static func captureWallpapers(for targets: [(NSScreen, WallpaperView)]) async {
        guard let content = try? await ScreenCapture.content() else { return }
        for (screen, view) in targets {
            let cg = screen.cgFrame
            guard let wallpaper = content.windows.first(where: {
                $0.owningApplication?.bundleIdentifier == "com.apple.dock"
                    && ($0.title ?? "").hasPrefix("Wallpaper")
                    && $0.frame.integral == cg.integral
            }) else { continue }
            let filter = SCContentFilter(desktopIndependentWindow: wallpaper)
            let config = SCStreamConfiguration()
            let s = CGFloat(filter.pointPixelScale)
            config.width = Int(filter.contentRect.width * s)
            config.height = Int(filter.contentRect.height * s)
            config.showsCursor = false
            if let img = try? await SCScreenshotManager.captureImage(contentFilter: filter, configuration: config) {
                view.image = NSImage(cgImage: img, size: screen.frame.size)
                view.needsDisplay = true
            }
        }
    }
}

final class WallpaperView: NSView {
    var image: NSImage?

    override func draw(_ dirtyRect: NSRect) {
        NSColor.black.setFill()
        bounds.fill()
        guard let image, image.size.width > 0, image.size.height > 0 else { return }
        // Aspect fill.
        let k = max(bounds.width / image.size.width, bounds.height / image.size.height)
        let size = CGSize(width: image.size.width * k, height: image.size.height * k)
        let rect = CGRect(x: bounds.midX - size.width / 2, y: bounds.midY - size.height / 2, width: size.width, height: size.height)
        image.draw(in: rect, from: .zero, operation: .copy, fraction: 1)
    }
}
