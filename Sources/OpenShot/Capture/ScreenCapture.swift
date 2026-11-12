import AppKit
import ScreenCaptureKit

/// A captured screenshot or recording, passed between capture, output and editor.
final class CaptureItem: Identifiable {
    let id = UUID()
    var image: CGImage          // full image; for videos, a poster frame
    let scale: CGFloat          // pixels per point
    var fileURL: URL?           // saved image file, if any
    var videoURL: URL?          // recording file, if this is a video/GIF
    var context = CaptureContext.none   // source app / window, for smart file names

    var kind: String {
        guard let v = videoURL else { return "Screenshot" }
        return v.pathExtension.lowercased() == "gif" ? "GIF" : "Recording"
    }

    var isVideo: Bool { videoURL != nil }
    var pointSize: CGSize { CGSize(width: CGFloat(image.width) / scale, height: CGFloat(image.height) / scale) }
    var nsImage: NSImage { NSImage(cgImage: image, size: pointSize) }

    init(image: CGImage, scale: CGFloat) {
        self.image = image
        self.scale = max(1, scale)
    }

    /// Loads an image file, reading its DPI to recover the Retina scale.
    static func load(url: URL) -> CaptureItem? {
        guard let src = CGImageSourceCreateWithURL(url as CFURL, nil),
              let img = CGImageSourceCreateImageAtIndex(src, 0, nil) else { return nil }
        let props = CGImageSourceCopyPropertiesAtIndex(src, 0, nil) as? [CFString: Any]
        let dpi = (props?[kCGImagePropertyDPIWidth] as? NSNumber)?.doubleValue ?? 144
        let item = CaptureItem(image: img, scale: CGFloat(max(72, dpi) / 72))
        item.fileURL = url
        return item
    }
}

enum CaptureError: LocalizedError {
    case noDisplay, noWindow, empty
    var errorDescription: String? {
        switch self {
        case .noDisplay: return "Display not found"
        case .noWindow: return "Window not found"
        case .empty: return "Nothing was captured"
        }
    }
}

extension NSScreen {
    var displayID: CGDirectDisplayID {
        (deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value ?? 0
    }

    /// Frame in CoreGraphics global coordinates (origin at top-left of the primary display).
    var cgFrame: CGRect {
        let primaryHeight = NSScreen.screens.first?.frame.height ?? frame.height
        return CGRect(x: frame.minX, y: primaryHeight - frame.maxY, width: frame.width, height: frame.height)
    }

    /// Converts a display-local, top-left-origin rect (points) into Cocoa global coordinates.
    func cocoaRect(fromLocal r: CGRect) -> CGRect {
        CGRect(x: frame.minX + r.minX, y: frame.maxY - r.maxY, width: r.width, height: r.height)
    }

    static var underMouse: NSScreen {
        let p = NSEvent.mouseLocation
        return screens.first { NSMouseInRect(p, $0.frame, false) } ?? main ?? screens[0]
    }

    static func with(displayID: CGDirectDisplayID) -> NSScreen? {
        screens.first { $0.displayID == displayID }
    }
}

/// Window info from CGWindowList, ordered front-to-back.
struct WindowInfo {
    let id: CGWindowID
    let frame: CGRect   // CoreGraphics global coordinates
    var pid: pid_t = 0
}

@MainActor
enum ScreenCapture {
    static func content() async throws -> SCShareableContent {
        try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
    }

    /// Own windows that must appear in captures and recordings (webcam bubble, keystroke HUD).
    static var includedWindowIDs: Set<CGWindowID> = []

    /// Display filter excluding this app's windows, except the desktop-icon cover windows and `includedWindowIDs`.
    static func displayFilter(_ display: SCDisplay, content: SCShareableContent) -> SCContentFilter {
        let pid = ProcessInfo.processInfo.processIdentifier
        let own = content.applications.filter { $0.processID == pid }
        let keep = DesktopIconsHider.shared.windowIDs.union(includedWindowIDs)
        let except = content.windows.filter { keep.contains($0.windowID) }
        return SCContentFilter(display: display, excludingApplications: own, exceptingWindows: except)
    }

    /// Captures a display, optionally restricted to a display-local rect in points (top-left origin).
    static func captureDisplay(_ displayID: CGDirectDisplayID, rect: CGRect?, showCursor: Bool) async throws -> (CGImage, CGFloat) {
        let content = try await content()
        guard let display = content.displays.first(where: { $0.displayID == displayID }) else { throw CaptureError.noDisplay }
        let filter = displayFilter(display, content: content)
        let scale = CGFloat(filter.pointPixelScale)
        let r = rect ?? CGRect(origin: .zero, size: filter.contentRect.size)

        let config = SCStreamConfiguration()
        if rect != nil { config.sourceRect = r }
        config.width = max(1, Int((r.width * scale).rounded()))
        config.height = max(1, Int((r.height * scale).rounded()))
        config.showsCursor = showCursor
        config.captureResolution = .best
        config.colorSpaceName = CGColorSpace.sRGB
        let image = try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: config)
        return (image, scale)
    }

    /// Captures a single window, independent of what overlaps it.
    static func captureWindow(id: CGWindowID, shadow: Bool) async throws -> (CGImage, CGFloat) {
        let content = try await content()
        guard let window = content.windows.first(where: { $0.windowID == id }) else { throw CaptureError.noWindow }
        let filter = SCContentFilter(desktopIndependentWindow: window)
        let scale = CGFloat(filter.pointPixelScale)
        let config = SCStreamConfiguration()
        config.width = max(1, Int((filter.contentRect.width * scale).rounded()))
        config.height = max(1, Int((filter.contentRect.height * scale).rounded()))
        config.ignoreShadowsSingleWindow = !shadow
        config.shouldBeOpaque = false
        config.showsCursor = false
        config.captureResolution = .best
        config.colorSpaceName = CGColorSpace.sRGB
        let image = try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: config)
        return (image, scale)
    }

    /// Full-resolution images of every display, used to "freeze" the screen during selection.
    static func captureAllDisplays() async -> [CGDirectDisplayID: CGImage] {
        var out: [CGDirectDisplayID: CGImage] = [:]
        for screen in NSScreen.screens {
            if let res = try? await captureDisplay(screen.displayID, rect: nil, showCursor: false) {
                out[screen.displayID] = res.0
            }
        }
        return out
    }

    /// Normal-layer, on-screen windows of other apps, front-to-back.
    static func onScreenWindows() -> [WindowInfo] {
        let pid = ProcessInfo.processInfo.processIdentifier
        guard let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] else {
            return []
        }
        return list.compactMap { d in
            guard let layer = (d[kCGWindowLayer as String] as? NSNumber)?.intValue, layer == 0,
                  let number = (d[kCGWindowNumber as String] as? NSNumber)?.uint32Value,
                  let owner = (d[kCGWindowOwnerPID as String] as? NSNumber)?.int32Value, owner != pid,
                  let boundsDict = d[kCGWindowBounds as String] as? NSDictionary,
                  let bounds = CGRect(dictionaryRepresentation: boundsDict as CFDictionary),
                  bounds.width > 40, bounds.height > 40 else { return nil }
            let alpha = (d[kCGWindowAlpha as String] as? NSNumber)?.doubleValue ?? 1
            guard alpha > 0.01 else { return nil }
            return WindowInfo(id: number, frame: bounds, pid: owner)
        }
    }
}
