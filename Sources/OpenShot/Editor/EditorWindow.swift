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
            HStack(spacing: 2) {
                ForEach(Tool.allCases) { tool in
                    Button { model.tool = tool } label: {
                        Image(systemName: tool.symbol)
                            .frame(width: 28, height: 26)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .background(model.tool == tool ? Color.accentColor.opacity(0.3) : .clear, in: RoundedRectangle(cornerRadius: 6))
                    .help(tool.label)
                }

                Divider().frame(height: 22).padding(.horizontal, 6)

                ForEach(swatches, id: \.self) { c in
                    Circle()
                        .fill(Color(nsColor: c))
                        .frame(width: 16, height: 16)
                        .overlay(Circle().stroke(model.color == c ? Color.accentColor : Color.gray.opacity(0.5), lineWidth: model.color == c ? 2 : 1))
                        .onTapGesture { model.color = c }
                }
                ColorPicker("", selection: colorBinding).labelsHidden().frame(width: 28)

                Image(systemName: "lineweight").foregroundStyle(.secondary).padding(.leading, 6)
                Slider(value: $model.lineWidth, in: 1...16).frame(width: 80)

                Button { model.redactSensitive() } label: {
                    if model.redacting {
                        ProgressView().controlSize(.small).frame(width: 16, height: 16)
                    } else {
                        Label("Redact", systemImage: "eye.slash")
                    }
                }
                .labelStyle(.iconOnly)
                .padding(.leading, 6)
                .keyboardShortcut("r", modifiers: [.command, .shift])
                .help("Hide emails, keys, card numbers and other sensitive text (⇧⌘R). Runs on this Mac.")

                Toggle(isOn: Binding(get: { model.isBalanced }, set: { _ in model.toggleBalance() })) {
                    Label("Margins", systemImage: "rectangle.center.inset.filled")
                }
                .labelStyle(.iconOnly)
                .toggleStyle(.button)
                .padding(.leading, 6)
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

                if model.tool == .crop, model.cropRect != nil {
                    Button("Apply Crop") { model.applyCrop() }.padding(.leading, 6)
                }

                Spacer(minLength: 8)

                Button { model.undo() } label: { Image(systemName: "arrow.uturn.backward") }
                    .keyboardShortcut("z", modifiers: .command).help("Undo")
                Button { model.redo() } label: { Image(systemName: "arrow.uturn.forward") }
                    .keyboardShortcut("z", modifiers: [.command, .shift]).help("Redo")
                Button { actions.pin() } label: { Image(systemName: "pin") }.help("Pin to screen")
                Image(systemName: "hand.draw")
                    .frame(width: 26, height: 22)
                    .help("Drag out to another app")
                    .onDrag {
                        guard let url = actions.drag() else { return NSItemProvider() }
                        return NSItemProvider(object: url as NSURL)
                    }
                Button("Copy") { actions.copy() }.keyboardShortcut("c", modifiers: [.command, .shift]).help("Copy image (⇧⌘C)")
                Button("Save As…") { actions.saveAs() }.keyboardShortcut("s", modifiers: [.command, .shift])
                Button("Save") { actions.save() }.keyboardShortcut("s", modifiers: .command).buttonStyle(.borderedProminent)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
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
        let size = CGSize(width: min(max(s.width + 48, 960) + panel, vf.width * 0.9),
                          height: min(max(s.height + 100, 520), vf.height * 0.9))
        let window = NSWindow(contentRect: CGRect(origin: .zero, size: size),
                              styleMask: [.titled, .closable, .resizable, .miniaturizable],
                              backing: .buffered, defer: false)
        super.init(window: window)
        window.title = item.fileURL?.lastPathComponent ?? "Annotate"
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.minSize = CGSize(width: 820, height: 420)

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
