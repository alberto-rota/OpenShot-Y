import AppKit

// MARK: - Capture context

/// Where a capture came from, used for smart file names and "by app" folders.
struct CaptureContext {
    var app: String?
    var window: String?

    static let none = CaptureContext()

    private static var ownPID: pid_t { ProcessInfo.processInfo.processIdentifier }

    private static func windowList(_ option: CGWindowListOption, _ id: CGWindowID = kCGNullWindowID) -> [[String: Any]] {
        (CGWindowListCopyWindowInfo(option, id) as? [[String: Any]]) ?? []
    }

    private static func from(info d: [String: Any]) -> CaptureContext {
        let app = d[kCGWindowOwnerName as String] as? String
        let title = (d[kCGWindowName as String] as? String).flatMap { $0.isEmpty ? nil : $0 }
        return CaptureContext(app: app, window: title)
    }

    private static func isNormal(_ d: [String: Any]) -> Bool {
        (d[kCGWindowLayer as String] as? NSNumber)?.intValue == 0
            && (d[kCGWindowOwnerPID as String] as? NSNumber)?.int32Value != ownPID
            && ((d[kCGWindowAlpha as String] as? NSNumber)?.doubleValue ?? 1) > 0.01
    }

    /// A specific window (window captures and window recordings).
    static func window(_ id: CGWindowID) -> CaptureContext {
        windowList(.optionIncludingWindow, id).first.map(from(info:)) ?? frontmost()
    }

    /// The topmost normal window under a point in CoreGraphics global coordinates.
    static func window(at p: CGPoint) -> CaptureContext {
        for d in windowList([.optionOnScreenOnly, .excludeDesktopElements]) where isNormal(d) {
            guard let b = d[kCGWindowBounds as String] as? NSDictionary,
                  let r = CGRect(dictionaryRepresentation: b as CFDictionary), r.contains(p) else { continue }
            return from(info: d)
        }
        return frontmost()
    }

    /// The frontmost app (not OpenShot) and its frontmost window.
    static func frontmost() -> CaptureContext {
        guard let app = NSWorkspace.shared.frontmostApplication, app.processIdentifier != ownPID else {
            return CaptureContext(app: nil, window: nil)
        }
        let pid = app.processIdentifier
        let top = windowList([.optionOnScreenOnly, .excludeDesktopElements]).first {
            isNormal($0) && ($0[kCGWindowOwnerPID as String] as? NSNumber)?.int32Value == pid
        }
        return CaptureContext(app: app.localizedName, window: top.flatMap { from(info: $0).window })
    }

    /// Context for a selection: the picked window, the full display's frontmost app, or the window under the area.
    @MainActor
    static func from(_ sel: SelectionResult) -> CaptureContext {
        if let wid = sel.windowID { return window(wid) }
        if sel.isFullDisplay { return frontmost() }
        let f = sel.screen.cgFrame
        return window(at: CGPoint(x: f.minX + sel.rect.midX, y: f.minY + sel.rect.midY))
    }
}

// MARK: - Naming

enum Naming {
    static let defaultTemplate = "{app} – {window} {date} at {time}"
    static let tokens = ["{app}", "{window}", "{type}", "{date}", "{time}"]

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; return f
    }()
    private static let timeFormatter: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "HH.mm.ss"; return f
    }()
    private static let monthFormatter: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "yyyy-MM"; return f
    }()

    /// File name without extension, from the user's template. Empty tokens drop their separators.
    static func baseName(template: String = Prefs.nameTemplate, kind: String, context: CaptureContext,
                         date: Date = Date()) -> String {
        let window = context.window.map { $0.count > 60 ? String($0.prefix(59)) + "…" : $0 } ?? ""
        let app = context.app ?? ""
        var s = template.isEmpty ? defaultTemplate : template
        // Empty tokens become a marker first, so only the separator touching an empty token is dropped
        // (separators inside a window title, like "GitHub – Pull Request", are kept).
        let empty = "\u{1}"
        let values: [(String, String)] = [
            ("{app}", app), ("{window}", window == app ? "" : window), ("{type}", kind),
            ("{date}", dateFormatter.string(from: date)), ("{time}", timeFormatter.string(from: date)),
        ]
        for token in values.map(\.0) { s = s.replacingOccurrences(of: token, with: "\u{2}\(token)\u{2}") }
        let sep = #"(?:–|—|\||·|-)"#
        for (token, value) in values where value.isEmpty {
            s = s.replacingOccurrences(of: "\u{2}\(token)\u{2}", with: empty)
        }
        // Drop the separator before an empty token; only if there is none (start of name), drop the one after.
        let handled = "\u{3}"
        s = s.replacingOccurrences(of: #"\s+"# + sep + #"\s*"# + empty, with: handled, options: .regularExpression)
        s = s.replacingOccurrences(of: empty + #"\s*"# + sep + #"\s+"#, with: "", options: .regularExpression)
        s = s.replacingOccurrences(of: empty, with: "").replacingOccurrences(of: handled, with: "")
        for (token, value) in values { s = s.replacingOccurrences(of: "\u{2}\(token)\u{2}", with: value) }
        // Characters macOS or Finder don't like in file names.
        s = s.replacingOccurrences(of: #"[/:\\\n\r\t]"#, with: "-", options: .regularExpression)
        s = s.replacingOccurrences(of: #"\s{2,}"#, with: " ", options: .regularExpression)
        s = s.trimmingCharacters(in: CharacterSet(charactersIn: " .-"))
        if s.isEmpty { s = "\(kind) \(dateFormatter.string(from: date)) at \(timeFormatter.string(from: date))" }
        if s.count > 200 { s = String(s.prefix(200)) }
        return s
    }

    /// Save folder for a new file, including the organization subfolder.
    static func directory(context: CaptureContext, date: Date = Date()) -> URL {
        let root = Prefs.saveDirectory
        let sub: String?
        switch Prefs.folderOrganization {
        case "day": sub = dateFormatter.string(from: date)
        case "month": sub = monthFormatter.string(from: date)
        case "app": sub = (context.app?.isEmpty == false ? context.app! : "Other")
            .replacingOccurrences(of: "/", with: "-").replacingOccurrences(of: ":", with: "-")
        default: sub = nil
        }
        return sub.map { root.appendingPathComponent($0, isDirectory: true) } ?? root
    }

    /// A unique, not-yet-existing URL for a new capture file; creates the folder.
    static func newURL(kind: String, context: CaptureContext, ext: String) -> URL {
        let now = Date()
        let dir = directory(context: context, date: now)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return ImageFiles.uniqueURL(in: dir, base: baseName(kind: kind, context: context, date: now), ext: ext)
    }

    // MARK: Ownership marker

    private static let attr = "app.openshot.capture"
    private static let legacyAttr = "dev.framegrab.capture"   // files saved before the rename

    /// Tags a file as created by OpenShot, so auto-cleanup never touches anything else.
    static func markOwned(_ url: URL) {
        let value: [UInt8] = [49]
        _ = url.withUnsafeFileSystemRepresentation { path in
            guard let path else { return Int32(-1) }
            return setxattr(path, attr, value, value.count, 0, 0)
        }
    }

    static func isOwned(_ url: URL) -> Bool {
        url.withUnsafeFileSystemRepresentation { path in
            guard let path else { return false }
            return getxattr(path, attr, nil, 0, 0, 0) >= 0 || getxattr(path, legacyAttr, nil, 0, 0, 0) >= 0
        }
    }
}

// MARK: - Cleanup

@MainActor
enum Cleanup {
    private static var timer: Timer?
    private static let mediaExtensions: Set<String> = ["png", "jpg", "jpeg", "heic", "mp4", "mov", "gif"]

    static func start() {
        timer?.invalidate()
        // First run shortly after launch, then every 6 hours.
        DispatchQueue.main.asyncAfter(deadline: .now() + 20) { MainActor.assumeIsolated { runAutomatic() } }
        timer = Timer.scheduledTimer(withTimeInterval: 6 * 3600, repeats: true) { _ in
            MainActor.assumeIsolated { runAutomatic() }
        }
    }

    private static func runAutomatic() {
        let days = Prefs.cleanupDays
        guard days > 0 else { return }
        let n = trash(candidates(olderThan: days))
        if n > 0 { Toast.show("Moved \(n) old capture\(n == 1 ? "" : "s") to the Trash", symbol: "trash", duration: 3) }
    }

    /// OpenShot-made files in the save folder (and one level of subfolders) older than `days`.
    static func candidates(olderThan days: Int) -> [URL] {
        let fm = FileManager.default
        let cutoff = Date().addingTimeInterval(-Double(days) * 86400)
        let keys: [URLResourceKey] = [.creationDateKey, .isDirectoryKey]
        func files(in dir: URL) -> [URL] {
            (try? fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: keys, options: [.skipsHiddenFiles])) ?? []
        }
        var out: [URL] = []
        let root = Prefs.saveDirectory
        for url in files(in: root) {
            let isDir = (try? url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) ?? false
            for f in isDir ? files(in: url) : [url] {
                guard mediaExtensions.contains(f.pathExtension.lowercased()), Naming.isOwned(f),
                      let created = try? f.resourceValues(forKeys: [.creationDateKey]).creationDate,
                      created < cutoff else { continue }
                out.append(f)
            }
        }
        return out
    }

    /// Moves files to the Trash (recoverable). Removes subfolders left empty. Returns how many were moved.
    @discardableResult
    static func trash(_ urls: [URL]) -> Int {
        let fm = FileManager.default
        var n = 0
        var parents: Set<URL> = []
        for u in urls {
            if (try? fm.trashItem(at: u, resultingItemURL: nil)) != nil {
                n += 1
                parents.insert(u.deletingLastPathComponent())
            }
        }
        let root = Prefs.saveDirectory.standardizedFileURL
        for dir in parents where dir.standardizedFileURL != root {
            let left = (try? fm.contentsOfDirectory(atPath: dir.path).filter { $0 != ".DS_Store" }) ?? ["?"]
            if left.isEmpty { try? fm.trashItem(at: dir, resultingItemURL: nil) }
        }
        return n
    }

    /// "Clean Up Now…": confirm, then trash.
    static func runManually() {
        let days = Prefs.cleanupDays > 0 ? Prefs.cleanupDays : 30
        let list = candidates(olderThan: days)
        NSApp.activate()
        guard !list.isEmpty else {
            let a = NSAlert()
            a.messageText = "Nothing to clean up"
            a.informativeText = "No OpenShot-Y captures older than \(days) days in \(Prefs.saveDirectory.path)."
            a.runModal()
            return
        }
        let a = NSAlert()
        a.messageText = "Move \(list.count) capture\(list.count == 1 ? "" : "s") older than \(days) days to the Trash?"
        a.informativeText = "Only files OpenShot-Y created in your save folder are included. You can restore them from the Trash."
        a.addButton(withTitle: "Move to Trash")
        a.addButton(withTitle: "Cancel")
        guard a.runModal() == .alertFirstButtonReturn else { return }
        let n = trash(list)
        Toast.show("Moved \(n) capture\(n == 1 ? "" : "s") to the Trash", symbol: "trash")
    }
}

// MARK: - Tidy Desktop

@MainActor
enum DesktopTidy {
    static var destination: URL {
        FileManager.default.urls(for: .picturesDirectory, in: .userDomainMask).first!
            .appendingPathComponent("Screenshots", isDirectory: true)
    }

    /// Screenshot-like files on the Desktop: macOS screenshots / recordings and OpenShot captures.
    static func candidates() -> [URL] {
        let fm = FileManager.default
        guard let desktop = fm.urls(for: .desktopDirectory, in: .userDomainMask).first,
              let items = try? fm.contentsOfDirectory(at: desktop, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])
        else { return [] }
        var prefixes = ["Screenshot ", "Screen Shot ", "Screen Recording ", "OpenShot ", "OpenShot-Y ", "FrameGrab "]
        if let custom = UserDefaults(suiteName: "com.apple.screencapture")?.string(forKey: "name"), !custom.isEmpty {
            prefixes.append(custom + " ")
        }
        let exts: Set<String> = ["png", "jpg", "jpeg", "heic", "tiff", "pdf", "mov", "mp4", "gif"]
        return items.filter { u in
            guard exts.contains(u.pathExtension.lowercased()) else { return false }
            return Naming.isOwned(u) || prefixes.contains { u.lastPathComponent.hasPrefix($0) }
        }
    }

    static func run() {
        let list = candidates()
        NSApp.activate()
        let dest = destination
        guard !list.isEmpty else {
            let a = NSAlert()
            a.messageText = "Your Desktop is already tidy"
            a.informativeText = "No screenshots or screen recordings found on the Desktop."
            a.runModal()
            return
        }
        let a = NSAlert()
        a.messageText = "Move \(list.count) screenshot\(list.count == 1 ? "" : "s") off the Desktop?"
        a.informativeText = "They'll be moved to \(dest.path.replacingOccurrences(of: NSHomeDirectory(), with: "~")), in a folder per month. Nothing is deleted."
        a.addButton(withTitle: "Move")
        a.addButton(withTitle: "Cancel")
        guard a.runModal() == .alertFirstButtonReturn else { return }

        let fm = FileManager.default
        let month = DateFormatter(); month.dateFormat = "yyyy-MM"
        var moved = 0
        for u in list {
            let created = (try? u.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? Date()
            let dir = dest.appendingPathComponent(month.string(from: created), isDirectory: true)
            try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
            let target = ImageFiles.uniqueURL(in: dir, base: u.deletingPathExtension().lastPathComponent, ext: u.pathExtension)
            if (try? fm.moveItem(at: u, to: target)) != nil { moved += 1 }
        }
        Toast.show("Moved \(moved) file\(moved == 1 ? "" : "s") to Pictures › Screenshots", symbol: "folder")
        NSWorkspace.shared.activateFileViewerSelecting([dest])
    }
}
