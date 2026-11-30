import AppKit
import UniformTypeIdentifiers

/// Optional downscaling when images leave the app (save, and copy/drag if enabled).
/// The DPI is lowered by the same factor, so the picture keeps its size in points.
enum ExportSize: String, CaseIterable, Identifiable {
    case full, standard, threeQuarters, half

    var id: String { rawValue }

    var label: String {
        switch self {
        case .full: return "Full resolution"
        case .standard: return "Standard (1×)"
        case .threeQuarters: return "75%"
        case .half: return "50%"
        }
    }

    static var current: ExportSize { ExportSize(rawValue: UserDefaults.standard.string(forKey: "exportSize") ?? "") ?? .full }
    static var maxWidth: Int { UserDefaults.standard.integer(forKey: "exportMaxWidth") }
    static var appliesToClipboard: Bool { UserDefaults.standard.bool(forKey: "exportSizeOnCopy") }

    /// Size factor for an image captured at `scale` pixels per point.
    func factor(width: Int, scale: CGFloat, maxWidth: Int) -> CGFloat {
        var f: CGFloat
        switch self {
        case .full: f = 1
        case .standard: f = 1 / max(1, scale)
        case .threeQuarters: f = 0.75
        case .half: f = 0.5
        }
        if maxWidth > 0, CGFloat(width) * f > CGFloat(maxWidth) { f = CGFloat(maxWidth) / CGFloat(width) }
        return min(1, f)
    }

    func outputSize(of image: CGImage, scale: CGFloat, maxWidth: Int = ExportSize.maxWidth) -> CGSize {
        let f = factor(width: image.width, scale: scale, maxWidth: maxWidth)
        return CGSize(width: max(1, (CGFloat(image.width) * f).rounded()), height: max(1, (CGFloat(image.height) * f).rounded()))
    }

    /// Returns the (possibly) downscaled image and its new pixels-per-point scale.
    func apply(_ image: CGImage, scale: CGFloat, maxWidth: Int = ExportSize.maxWidth) -> (CGImage, CGFloat) {
        let f = factor(width: image.width, scale: scale, maxWidth: maxWidth)
        guard f < 0.999 else { return (image, scale) }
        let size = outputSize(of: image, scale: scale, maxWidth: maxWidth)
        let w = Int(size.width), h = Int(size.height)
        guard let cs = CGColorSpace(name: CGColorSpace.sRGB),
              let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: cs,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return (image, scale) }
        ctx.interpolationQuality = .high
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
        guard let out = ctx.makeImage() else { return (image, scale) }
        return (out, scale * CGFloat(w) / CGFloat(image.width))
    }
}

enum ImageFiles {
    private static let formatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd 'at' HH.mm.ss"
        return f
    }()

    static func baseName(prefix: String = "OpenShot") -> String {
        "\(prefix) \(formatter.string(from: Date()))"
    }

    static var preferredType: UTType { Prefs.imageFormat == "jpg" ? .jpeg : .png }

    static func encode(_ image: CGImage, type: UTType, scale: CGFloat) -> Data? {
        let data = NSMutableData()
        guard let dest = CGImageDestinationCreateWithData(data, type.identifier as CFString, 1, nil) else { return nil }
        var props: [CFString: Any] = [
            kCGImagePropertyDPIWidth: 72 * scale,
            kCGImagePropertyDPIHeight: 72 * scale,
        ]
        if type == .jpeg { props[kCGImageDestinationLossyCompressionQuality] = 0.9 }
        CGImageDestinationAddImage(dest, image, props as CFDictionary)
        guard CGImageDestinationFinalize(dest) else { return nil }
        return data as Data
    }

    /// Encodes with the export size from Settings (or an explicit one).
    static func encodeForExport(_ item: CaptureItem, type: UTType, size: ExportSize = .current, maxWidth: Int = ExportSize.maxWidth) -> Data? {
        let (img, scale) = size.apply(item.image, scale: item.scale, maxWidth: maxWidth)
        return encode(img, type: type, scale: scale)
    }

    static func uniqueURL(in dir: URL, base: String, ext: String) -> URL {
        var url = dir.appendingPathComponent("\(base).\(ext)")
        var n = 2
        while FileManager.default.fileExists(atPath: url.path) {
            url = dir.appendingPathComponent("\(base) (\(n)).\(ext)")
            n += 1
        }
        return url
    }

    /// Saves the item. Overwrites its existing file if it has one, else creates a new file in the save folder.
    @discardableResult
    static func save(_ item: CaptureItem, overwrite: Bool = true) -> URL? {
        let url: URL
        let type: UTType
        if overwrite, let existing = item.fileURL {
            url = existing
            type = UTType(filenameExtension: existing.pathExtension) ?? .png
        } else {
            type = preferredType
            url = Naming.newURL(kind: item.kind, context: item.context, ext: type == .jpeg ? "jpg" : "png")
        }
        guard let data = encodeForExport(item, type: type) else { return nil }
        do {
            try data.write(to: url, options: .atomic)
            Naming.markOwned(url)
            item.fileURL = url
            return url
        } catch {
            NSLog("OpenShot: save failed: \(error)")
            return nil
        }
    }

    /// Save panel ("Save As…") with a size menu for this file.
    @MainActor
    static func saveAs(_ item: CaptureItem) {
        NSApp.activate()
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.png, .jpeg]
        panel.nameFieldStringValue = Naming.baseName(kind: item.kind, context: item.context) + ".png"
        panel.directoryURL = Prefs.saveDirectory

        let popup = NSPopUpButton(frame: .zero, pullsDown: false)
        for size in ExportSize.allCases {
            let px = size.outputSize(of: item.image, scale: item.scale, maxWidth: 0)
            popup.addItem(withTitle: "\(size.label): \(Int(px.width)) × \(Int(px.height))")
            popup.lastItem?.representedObject = size.rawValue
        }
        popup.selectItem(at: ExportSize.allCases.firstIndex(of: .current) ?? 0)
        let label = NSTextField(labelWithString: "Size:")
        let row = NSStackView(views: [label, popup])
        row.edgeInsets = NSEdgeInsets(top: 8, left: 12, bottom: 8, right: 12)
        panel.accessoryView = row

        guard panel.runModal() == .OK, let url = panel.url else { return }
        let size = ExportSize(rawValue: popup.selectedItem?.representedObject as? String ?? "") ?? .full
        let type = UTType(filenameExtension: url.pathExtension) ?? .png
        if let data = encodeForExport(item, type: type, size: size, maxWidth: 0) {
            try? data.write(to: url, options: .atomic)
            item.fileURL = url
        }
    }

    /// A file URL for drag-and-drop: the saved file, the video, or a temporary PNG.
    static func dragURL(for item: CaptureItem) -> URL? {
        if let v = item.videoURL { return v }
        if let f = item.fileURL, FileManager.default.fileExists(atPath: f.path) { return f }
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("OpenShot", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent(Naming.baseName(kind: item.kind, context: item.context) + ".png")
        let data = ExportSize.appliesToClipboard ? encodeForExport(item, type: .png) : encode(item.image, type: .png, scale: item.scale)
        guard let data else { return nil }
        try? data.write(to: url)
        return url
    }
}

enum Clipboard {
    static func copy(_ item: CaptureItem) {
        let pb = NSPasteboard.general
        pb.clearContents()
        if let video = item.videoURL {
            pb.writeObjects([video as NSURL])
            return
        }
        pb.declareTypes([.png, .tiff], owner: nil)
        var image = item.image, scale = item.scale
        if ExportSize.appliesToClipboard { (image, scale) = ExportSize.current.apply(image, scale: scale) }
        if let png = ImageFiles.encode(image, type: .png, scale: scale) {
            pb.setData(png, forType: .png)
        }
        let ns = NSImage(cgImage: image, size: CGSize(width: CGFloat(image.width) / scale, height: CGFloat(image.height) / scale))
        if let tiff = ns.tiffRepresentation {
            pb.setData(tiff, forType: .tiff)
        }
    }

    static func copy(text: String) {
        let pb = NSPasteboard.general
        pb.clearContents()
        pb.setString(text, forType: .string)
    }
}

enum Sound {
    private static let shutter: NSSound? = {
        let path = "/System/Library/Components/CoreAudio.component/Contents/SharedSupport/SystemSounds/system/Screen Capture.aif"
        return NSSound(contentsOfFile: path, byReference: true)
    }()

    static func shutterIfEnabled() {
        guard Prefs.playSound else { return }
        shutter?.stop()
        shutter?.play()
    }
}

/// What happens after every capture, driven by the "After capture" settings.
@MainActor
enum OutputPipeline {
    static func handle(_ item: CaptureItem) {
        let action = Prefs.afterCaptureAction
        let saves = action.saves && !item.isVideo
        if saves { ImageFiles.save(item, overwrite: false) }
        if action.copies { Clipboard.copy(item) }
        if Prefs.historyEnabled, !item.isVideo { History.add(item) }

        if Prefs.afterOpenEditor, !item.isVideo {
            EditorWindowController.open(item)
        } else if Prefs.afterShowOverlay, !OneShot.isActive {   // one-shot: the app quits right after, so just confirm
            QuickAccess.shared.show(item)
        } else {
            // No overlay: confirm what happened so the capture does not vanish silently.
            switch (saves, action.copies) {
            case (true, true): Toast.show("Saved and copied to clipboard")
            case (true, false): Toast.show("Saved")
            case (false, true): Toast.show("Copied to clipboard")
            case (false, false): break
            }
        }
    }
}
