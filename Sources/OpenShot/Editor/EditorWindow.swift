import AppKit
import SwiftUI

struct EditorActions {
    let copy: () -> Void
    let save: () -> Void
    let saveAs: () -> Void
    let pin: () -> Void
    let drag: () -> URL?
}

struct EditorView: View {
    @ObservedObject var model: EditorModel
    let actions: EditorActions

    private let swatches: [NSColor] = [.systemRed, .systemOrange, .systemYellow, .systemGreen, .systemBlue, .systemPurple, .black, .white]

    private var colorBinding: Binding<Color> {
        Binding(get: { Color(nsColor: model.color) }, set: { model.color = NSColor($0) })
    }

    var body: some View {
        HStack(spacing: 0) {
            CanvasRepresentable(model: model)
            Divider()
            sidebar.frame(width: 288)
        }
    }

    // MARK: Sidebar

    /// Every tool and option, grouped by feature; the history and sharing controls stay pinned at the bottom.
    private var sidebar: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    ForEach(ToolGroup.allCases) { group in
                        SidebarSection(group.title, symbol: group.symbol) {
                            HStack(spacing: 4) {
                                ForEach(group.tools) { toolButton($0) }
                                if group == .privacy { redactButton }
                                Spacer(minLength: 0)
                                if group == .adjust, model.tool == .crop, model.cropRect != nil {
                                    Button("Apply Crop") { model.applyCrop() }
                                        .controlSize(.small)
                                        .help("Apply the crop (Return)")
                                }
                            }
                        }
                    }
                    Divider()
                    styleSection
                    Divider()
                    EditorInspector(model: model)
                }
                .padding(14)
            }
            Divider()
            footer
        }
        .frame(maxHeight: .infinity)
        .background(.background.secondary)
    }

    private var styleSection: some View {
        SidebarSection("Style", symbol: "paintpalette") {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 7) {
                    ForEach(swatches, id: \.self) { c in
                        Circle()
                            .fill(Color(nsColor: c))
                            .frame(width: 18, height: 18)
                            .overlay(Circle().stroke(model.color == c ? Color.accentColor : Color.gray.opacity(0.5), lineWidth: model.color == c ? 2 : 1))
                            .contentShape(Circle())
                            .onTapGesture { model.color = c }
                    }
                    ColorPicker("", selection: colorBinding).labelsHidden().fixedSize().help("Custom color")
                }
                HStack(spacing: 8) {
                    Text("Width").frame(width: 58, alignment: .leading)
                    Slider(value: $model.lineWidth, in: 1...16)
                    Text("\(Int(model.lineWidth.rounded())) pt")
                        .font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                        .frame(width: 42, alignment: .trailing)
                }
                .help("Line width")
            }
        }
    }

    private var footer: some View {
        VStack(spacing: 8) {
            HStack(spacing: 4) {
                Button { model.undo() } label: { Image(systemName: "arrow.uturn.backward").frame(width: 22) }
                    .keyboardShortcut("z", modifiers: .command).help("Undo (⌘Z)")
                Button { model.redo() } label: { Image(systemName: "arrow.uturn.forward").frame(width: 22) }
                    .keyboardShortcut("z", modifiers: [.command, .shift]).help("Redo (⇧⌘Z)")
                Spacer()
                Button { actions.pin() } label: { Image(systemName: "pin").frame(width: 22) }.help("Pin to screen")
                Image(systemName: "hand.draw")
                    .frame(width: 30, height: 22)
                    .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 5))
                    .help("Drag out to another app")
                    .onDrag {
                        guard let url = actions.drag() else { return NSItemProvider() }
                        return NSItemProvider(object: url as NSURL)
                    }
            }
            HStack(spacing: 6) {
                Button { actions.copy() } label: { Text("Copy").frame(maxWidth: .infinity) }
                    .keyboardShortcut("c", modifiers: [.command, .shift]).help("Copy image (⇧⌘C)")
                Button { actions.saveAs() } label: { Text("Save As…").frame(maxWidth: .infinity) }
                    .keyboardShortcut("s", modifiers: [.command, .shift])
                Button { actions.save() } label: { Text("Save").frame(maxWidth: .infinity) }
                    .keyboardShortcut("s", modifiers: .command).buttonStyle(.borderedProminent)
            }
        }
        .padding(12)
    }

    private func toolButton(_ tool: Tool) -> some View {
        Button { model.tool = tool } label: {
            Image(systemName: tool.symbol)
                .font(.system(size: 14))
                .frame(width: 34, height: 30)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(model.tool == tool ? Color.accentColor : Color.primary)
        .background(model.tool == tool ? Color.accentColor.opacity(0.22) : Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 7))
        .help(tool.label)
    }

    private var redactButton: some View {
        Button { model.redactSensitive() } label: {
            Group {
                if model.redacting {
                    ProgressView().controlSize(.small)
                } else {
                    Label("Redact", systemImage: "eye.slash").font(.system(size: 12, weight: .medium))
                }
            }
            .padding(.horizontal, 10)
            .frame(height: 30)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 7))
        .keyboardShortcut("r", modifiers: [.command, .shift])
        .help("Auto-redact: hide emails, keys, card numbers and other sensitive text (⇧⌘R). Runs on this Mac.")
    }
}

/// One feature group in the editor sidebar: a small header with the group's controls underneath.
struct SidebarSection<Content: View>: View {
    let title: String
    let symbol: String
    let accessory: AnyView?
    @ViewBuilder let content: Content

    init(_ title: String, symbol: String, accessory: AnyView? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.symbol = symbol
        self.accessory = accessory
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label(title, systemImage: symbol).font(.system(size: 12, weight: .semibold))
                Spacer()
                if let accessory { accessory }
            }
            content
        }
    }
}

@MainActor
final class EditorWindowController: NSWindowController, NSWindowDelegate {
    private static var controllers: [EditorWindowController] = []
    let model: EditorModel

    static func open(_ item: CaptureItem) {
        let c = EditorWindowController(item: item)
        controllers.append(c)
        NSApp.activate()
        c.showWindow(nil)
        c.window?.makeKeyAndOrderFront(nil)
    }

    init(item: CaptureItem) {
        model = EditorModel(item: item)
        let vf = NSScreen.underMouse.visibleFrame
        let s = item.pointSize
        let size = CGSize(width: min(max(s.width + 48, 640) + 288, vf.width * 0.9),
                          height: min(max(s.height + 100, 520), vf.height * 0.9))
        let window = NSWindow(contentRect: CGRect(origin: .zero, size: size),
                              styleMask: [.titled, .closable, .resizable, .miniaturizable],
                              backing: .buffered, defer: false)
        super.init(window: window)
        window.title = item.fileURL?.lastPathComponent ?? "Annotate"
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.minSize = CGSize(width: 760, height: 520)

        let actions = EditorActions(
            copy: { [weak self] in self?.copy() },
            save: { [weak self] in self?.save() },
            saveAs: { [weak self] in self?.saveAs() },
            pin: { [weak self] in self?.pin() },
            drag: { [weak self] in self.flatMap { ImageFiles.dragURL(for: $0.model.exportItem()) } }
        )
        window.contentView = NSHostingView(rootView: EditorView(model: model, actions: actions))
        window.center()
    }

    required init?(coder: NSCoder) { fatalError() }

    func windowWillClose(_ notification: Notification) {
        Self.controllers.removeAll { $0 === self }
    }

    private func copy() {
        Clipboard.copy(model.exportItem())
        Toast.show("Copied to clipboard")
    }

    private func save() {
        let out = model.exportItem()
        if let url = ImageFiles.save(out, overwrite: true) {
            model.item.fileURL = url
            window?.title = url.lastPathComponent
            if Prefs.historyEnabled { History.add(out) }
            Toast.show("Saved \(url.lastPathComponent)")
        }
    }

    private func saveAs() {
        let out = model.exportItem()
        out.fileURL = nil
        ImageFiles.saveAs(out)
        if let url = out.fileURL {
            model.item.fileURL = url
            window?.title = url.lastPathComponent
        }
    }

    private func pin() {
        PinWindow.pin(model.exportItem())
    }
}
