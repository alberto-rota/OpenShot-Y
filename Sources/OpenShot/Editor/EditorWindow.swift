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
        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 10) {
                ForEach(ToolGroup.allCases) { group in
                    ToolbarSection(group.title) {
                        ForEach(group.tools) { toolButton($0) }
                        if group == .adjust, model.tool == .crop, model.cropRect != nil {
                            Button("Apply") { model.applyCrop() }
                                .controlSize(.small)
                                .help("Apply the crop (Return)")
                        }
                        if group == .privacy { redactButton }
                    }
                }

                ToolbarSection("Style") {
                    ForEach(swatches, id: \.self) { c in
                        Circle()
                            .fill(Color(nsColor: c))
                            .frame(width: 15, height: 15)
                            .overlay(Circle().stroke(model.color == c ? Color.accentColor : Color.gray.opacity(0.5), lineWidth: model.color == c ? 2 : 1))
                            .contentShape(Circle())
                            .onTapGesture { model.color = c }
                    }
                    ColorPicker("", selection: colorBinding).labelsHidden().fixedSize().padding(.leading, 2).help("Custom color")
                    Image(systemName: "lineweight").foregroundStyle(.secondary).help("Line width")
                    Slider(value: $model.lineWidth, in: 1...16).frame(width: 64).help("Line width")
                }

                ToolbarSection("Layout") {
                    Toggle(isOn: Binding(get: { model.isBalanced }, set: { _ in model.toggleBalance() })) {
                        Label("Margins", systemImage: "rectangle.center.inset.filled")
                    }
                    .labelStyle(.iconOnly)
                    .toggleStyle(.button)
                    .keyboardShortcut("b", modifiers: [.command, .shift])
                    .help("Even margins: the same space around the content on every side (⇧⌘B). Adjust in the side panel.")

                    Toggle(isOn: $model.backdrop.enabled) {
                        Label("Background", systemImage: model.backdrop.enabled ? "photo.fill.on.rectangle.fill" : "photo.on.rectangle")
                    }
                    .labelStyle(.iconOnly)
                    .toggleStyle(.button)
                    .keyboardShortcut("b", modifiers: [.command, .option])
                    .help("Show the image on a background (⌥⌘B). Pick it in the side panel.")

                    Button { model.showInspector.toggle() } label: { Image(systemName: "sidebar.right") }
                        .keyboardShortcut("i", modifiers: [.command, .option])
                        .help(model.showInspector ? "Hide the side panel (⌥⌘I)" : "Show margins and background options (⌥⌘I)")
                }

                Spacer(minLength: 8)

                ToolbarSection("History") {
                    Button { model.undo() } label: { Image(systemName: "arrow.uturn.backward") }
                        .keyboardShortcut("z", modifiers: .command).help("Undo (⌘Z)")
                    Button { model.redo() } label: { Image(systemName: "arrow.uturn.forward") }
                        .keyboardShortcut("z", modifiers: [.command, .shift]).help("Redo (⇧⌘Z)")
                }

                ToolbarSection("Share") {
                    Button { actions.pin() } label: { Image(systemName: "pin") }.help("Pin to screen")
                    Image(systemName: "hand.draw")
                        .frame(width: 24, height: 22)
                        .help("Drag out to another app")
                        .onDrag {
                            guard let url = actions.drag() else { return NSItemProvider() }
                            return NSItemProvider(object: url as NSURL)
                        }
                    Button("Copy") { actions.copy() }.keyboardShortcut("c", modifiers: [.command, .shift]).help("Copy image (⇧⌘C)")
                    Button("Save As…") { actions.saveAs() }.keyboardShortcut("s", modifiers: [.command, .shift])
                    Button("Save") { actions.save() }.keyboardShortcut("s", modifiers: .command).buttonStyle(.borderedProminent)
                }
            }
            .padding(.horizontal, 10)
            .padding(.top, 6)
            .padding(.bottom, 4)
            .background(.bar)
            Divider()
            HStack(spacing: 0) {
                CanvasRepresentable(model: model)
                if model.showInspector {
                    Divider()
                    EditorInspector(model: model).frame(width: 280)
                }
            }
        }
    }

    private func toolButton(_ tool: Tool) -> some View {
        Button { model.tool = tool } label: {
            Image(systemName: tool.symbol)
                .frame(width: 26, height: 24)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(model.tool == tool ? Color.accentColor : Color.primary)
        .background(model.tool == tool ? Color.accentColor.opacity(0.22) : .clear, in: RoundedRectangle(cornerRadius: 5))
        .help(tool.label)
    }

    private var redactButton: some View {
        Button { model.redactSensitive() } label: {
            if model.redacting {
                ProgressView().controlSize(.small).frame(width: 16, height: 16)
            } else {
                Label("Redact", systemImage: "eye.slash")
            }
        }
        .labelStyle(.iconOnly)
        .keyboardShortcut("r", modifiers: [.command, .shift])
        .help("Auto-redact: hide emails, keys, card numbers and other sensitive text (⇧⌘R). Runs on this Mac.")
    }
}

/// A captioned cluster of toolbar controls: the controls sit on a soft rounded plate with the
/// feature name underneath, so related tools read as one group.
private struct ToolbarSection<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    init(_ title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(spacing: 2) {
            HStack(spacing: 2) { content }
                .padding(.horizontal, 3)
                .frame(height: 28)
                .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 7))
            Text(title)
                .font(.system(size: 9, weight: .medium))
                .foregroundStyle(.secondary)
                .fixedSize()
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
        let panel: CGFloat = model.showInspector ? 280 : 0
        let size = CGSize(width: min(max(s.width + 48, 1100) + panel, vf.width * 0.9),
                          height: min(max(s.height + 100, 520), vf.height * 0.9))
        let window = NSWindow(contentRect: CGRect(origin: .zero, size: size),
                              styleMask: [.titled, .closable, .resizable, .miniaturizable],
                              backing: .buffered, defer: false)
        super.init(window: window)
        window.title = item.fileURL?.lastPathComponent ?? "Annotate"
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.minSize = CGSize(width: 1000, height: 420)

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
