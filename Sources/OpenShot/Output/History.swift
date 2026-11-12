import AppKit
import SwiftUI
import ImageIO

/// Keeps a copy of the most recent captures in ~/Library/Application Support/OpenShot/History.
@MainActor
enum History {
    static let limit = 100

    static var directory: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = base.appendingPathComponent("OpenShot/History", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    static func add(_ item: CaptureItem) {
        guard let data = ImageFiles.encode(item.image, type: .png, scale: item.scale) else { return }
        let url = ImageFiles.uniqueURL(in: directory, base: ImageFiles.baseName(), ext: "png")
        try? data.write(to: url)
        prune()
    }

    static func items() -> [URL] {
        let keys: [URLResourceKey] = [.creationDateKey]
        let urls = (try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: keys)) ?? []
        return urls
            .filter { $0.pathExtension.lowercased() == "png" }
            .sorted {
                let a = (try? $0.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? .distantPast
                let b = (try? $1.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? .distantPast
                return a > b
            }
    }

    static func prune() {
        let all = items()
        guard all.count > limit else { return }
        all.dropFirst(limit).forEach { try? FileManager.default.removeItem(at: $0) }
    }

    static func clear() {
        items().forEach { try? FileManager.default.removeItem(at: $0) }
    }
}

@MainActor
final class HistoryModel: ObservableObject {
    @Published var urls: [URL] = []
    func reload() { urls = History.items() }
}

struct HistoryView: View {
    @ObservedObject var model: HistoryModel
    private let columns = [GridItem(.adaptive(minimum: 170), spacing: 12)]

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("\(model.urls.count) captures").foregroundStyle(.secondary)
                Spacer()
                Button("Open Folder") { NSWorkspace.shared.open(History.directory) }
                Button("Clear All", role: .destructive) { History.clear(); model.reload() }
            }
            .padding(10)
            Divider()
            if model.urls.isEmpty {
                ContentUnavailableView("No captures yet", systemImage: "photo.on.rectangle")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(model.urls, id: \.self) { url in
                            HistoryCell(url: url)
                                .onTapGesture(count: 2) { open(url) }
                                .contextMenu {
                                    Button("Open in Editor") { open(url) }
                                    Button("Copy") { if let i = CaptureItem.load(url: url) { Clipboard.copy(i) } }
                                    Button("Pin to Screen") { if let i = CaptureItem.load(url: url) { PinWindow.pin(i) } }
                                    Button("Show in Finder") { NSWorkspace.shared.activateFileViewerSelecting([url]) }
                                    Divider()
                                    Button("Delete", role: .destructive) {
                                        try? FileManager.default.removeItem(at: url)
                                        model.reload()
                                    }
                                }
                                .onDrag { NSItemProvider(object: url as NSURL) }
                        }
                    }
                    .padding(12)
                }
            }
        }
        .frame(minWidth: 560, minHeight: 420)
    }

    private func open(_ url: URL) {
        guard let item = CaptureItem.load(url: url) else { return }
        item.fileURL = nil   // edits create a new file rather than overwriting history
        EditorWindowController.open(item)
    }
}

struct HistoryCell: View {
    let url: URL
    // Hand-written State storage (no @State macro: the Command Line Tools lack the SwiftUIMacros plugin)
    private let _thumb = State<NSImage?>(initialValue: nil)
    private var thumb: NSImage? { get { _thumb.wrappedValue } nonmutating set { _thumb.wrappedValue = newValue } }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            ZStack {
                RoundedRectangle(cornerRadius: 8).fill(.quaternary)
                if let thumb {
                    Image(nsImage: thumb).resizable().aspectRatio(contentMode: .fit).padding(4)
                }
            }
            .frame(height: 110)
            Text(url.deletingPathExtension().lastPathComponent)
                .font(.caption).lineLimit(1).truncationMode(.middle).foregroundStyle(.secondary)
        }
        .task(id: url) { thumb = Self.thumbnail(url) }
    }

    private static func thumbnail(_ url: URL) -> NSImage? {
        guard let src = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        let opts: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceThumbnailMaxPixelSize: 360,
            kCGImageSourceCreateThumbnailWithTransform: true,
        ]
        guard let cg = CGImageSourceCreateThumbnailAtIndex(src, 0, opts as CFDictionary) else { return nil }
        return NSImage(cgImage: cg, size: .zero)
    }
}

@MainActor
enum HistoryWindowController {
    private static var window: NSWindow?
    private static let model = HistoryModel()

    static func show() {
        model.reload()
        if window == nil {
            let w = NSWindow(contentViewController: NSHostingController(rootView: HistoryView(model: model)))
            w.title = "Capture History"
            w.styleMask = [.titled, .closable, .resizable, .miniaturizable]
            w.setContentSize(CGSize(width: 720, height: 520))
            w.isReleasedWhenClosed = false
            w.center()
            window = w
        }
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
    }
}
