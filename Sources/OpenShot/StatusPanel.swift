import AppKit
import SwiftUI
import ImageIO

/// What the status panel can ask the app to do. AppDelegate carries them out.
enum PanelCommand {
    case shortcut(ShortcutAction)
    case timer(Int)
    case openHistoryItem(URL), copyHistoryItem(URL), pinHistoryItem(URL), revealHistoryItem(URL)
    case history, openImage, openVideo, tidyDesktop, cleanUp, closeAllPreviews
    case settings, about, quit
}

/// The panel that drops down from the aperture icon: capture modes as tiles, recent captures,
/// and the everyday toggles. Right-clicking the icon still opens the classic menu.
///
/// A non-activating panel, so it takes keys (Esc, number keys) without making OpenShot the
/// frontmost app: file names come from the app you were in.
@MainActor
final class StatusPanelController {
    static let shared = StatusPanelController()

    private var panel: StatusPanel?
    private let model = StatusPanelModel()
    private var clickMonitor: Any?
    private var keyMonitor: Any?
    private weak var anchor: NSStatusBarButton?
    var perform: (PanelCommand) -> Void = { _ in }

    var isShown: Bool { panel?.isVisible == true }

    func toggle(from button: NSStatusBarButton) {
        isShown ? close() : show(from: button)
    }

    func show(from button: NSStatusBarButton) {
        model.refresh()
        let panel = self.panel ?? makePanel()
        self.panel = panel
        anchor = button

        // Size to the content, then hang it under the icon, kept on screen.
        let host = panel.contentView!
        host.layoutSubtreeIfNeeded()
        let size = host.fittingSize
        guard let bw = button.window else { return }
        let b = bw.convertToScreen(button.convert(button.bounds, to: nil))
        let screen = bw.screen ?? NSScreen.main!
        let vf = screen.visibleFrame
        var x = b.midX - size.width / 2
        x = min(max(x, vf.minX + 8), vf.maxX - size.width - 8)
        panel.setFrame(CGRect(x: x, y: b.minY - 6 - size.height, width: size.width, height: size.height), display: true)

        panel.alphaValue = 0
        panel.makeKeyAndOrderFront(nil)
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.12
            panel.animator().alphaValue = 1
        }
        panel.invalidateShadow()
        button.highlight(true)

        // Closes on a click anywhere else, like a menu.
        clickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown]) { [weak self] _ in
            MainActor.assumeIsolated { self?.close() }
        }
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] e in
            let code = e.keyCode, chars = e.charactersIgnoringModifiers, win = e.windowNumber
            let mods = e.modifierFlags.intersection([.command, .option, .control, .shift])
            let handled = MainActor.assumeIsolated { self?.handleKey(code: code, chars: chars, plain: mods.isEmpty, window: win) == true }
            return handled ? nil : e
        }
    }

    func close() {
        guard let panel, panel.isVisible else { return }
        if let m = clickMonitor { NSEvent.removeMonitor(m); clickMonitor = nil }
        if let m = keyMonitor { NSEvent.removeMonitor(m); keyMonitor = nil }
        anchor?.highlight(false)
        model.hovered = nil
        panel.orderOut(nil)
    }

    /// Closes first, then acts once the panel is off screen, so it never shows up in a capture.
    func run(_ cmd: PanelCommand) {
        close()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [perform] in
            MainActor.assumeIsolated { perform(cmd) }
        }
    }

    /// Esc closes; the digits pick a mode, the same numbers as the default shortcuts.
    private func handleKey(code: UInt16, chars: String?, plain: Bool, window: Int) -> Bool {
        guard isShown, let panel, window == panel.windowNumber else { return false }
        if code == 53 { close(); return true }
        if plain, let ch = chars, let a = StatusPanelModel.digitActions[ch] {
            run(.shortcut(a)); return true
        }
        return false
    }

    private func makePanel() -> StatusPanel {
        let p = StatusPanel()
        p.onResign = { [weak self] in self?.close() }
        let root = StatusPanelView(model: model, run: { [weak self] in self?.run($0) })
        let host = NSHostingView(rootView: root)
        host.sizingOptions = [.intrinsicContentSize]

        let fx = NSVisualEffectView()
        fx.material = .popover
        fx.blendingMode = .behindWindow
        fx.state = .active
        fx.wantsLayer = true
        fx.layer?.cornerRadius = 14
        fx.layer?.masksToBounds = true
        fx.layer?.borderWidth = 0.5
        fx.layer?.borderColor = NSColor.separatorColor.cgColor
        host.translatesAutoresizingMaskIntoConstraints = false
        fx.addSubview(host)
        NSLayoutConstraint.activate([
            host.leadingAnchor.constraint(equalTo: fx.leadingAnchor),
            host.trailingAnchor.constraint(equalTo: fx.trailingAnchor),
            host.topAnchor.constraint(equalTo: fx.topAnchor),
            host.bottomAnchor.constraint(equalTo: fx.bottomAnchor),
        ])
        p.contentView = fx
        return p
    }
}

final class StatusPanel: NSPanel {
    var onResign: () -> Void = {}

    init() {
        super.init(contentRect: CGRect(x: 0, y: 0, width: 340, height: 400),
                   styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        level = .popUpMenu
        isReleasedWhenClosed = false
        hidesOnDeactivate = false
        becomesKeyOnlyIfNeeded = false
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
    }

    override var canBecomeKey: Bool { true }
    override func resignKey() {
        super.resignKey()
        onResign()          // a capture overlay or another window took over
    }
}

// MARK: - Model

@MainActor
final class StatusPanelModel: ObservableObject {
    @Published var hovered: String?
    @Published var recent: [URL] = []
    @Published var thumbs: [URL: NSImage] = [:]
    @Published var autoPad = false
    @Published var hideIcons = false
    @Published var after: AfterCaptureAction = .saveAndCopy
    @Published var canRestore = false
    @Published var timerSeconds = 5

    static let digitActions: [String: ShortcutAction] = [
        "0": .allInOne, "1": .area, "2": .window, "3": .fullscreen, "4": .scrolling,
        "5": .record, "6": .ocr, "7": .previous, "8": .timer, "9": .detect,
    ]

    func refresh() {
        autoPad = Prefs.autoBalancePadding
        hideIcons = DesktopIconsHider.shared.isHidden
        after = Prefs.afterCaptureAction
        canRestore = QuickAccess.shared.canRestore
        timerSeconds = Prefs.selfTimerSeconds
        recent = Array(History.items().prefix(5))
        for url in recent where thumbs[url] == nil { thumbs[url] = Self.thumbnail(url) }
        thumbs = thumbs.filter { recent.contains($0.key) }
    }

    func shortcut(_ a: ShortcutAction) -> String { ShortcutStore.shared.combo(a)?.display ?? "" }

    private static func thumbnail(_ url: URL) -> NSImage? {
        guard let src = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        let opts: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceThumbnailMaxPixelSize: 200,
            kCGImageSourceCreateThumbnailWithTransform: true,
        ]
        guard let cg = CGImageSourceCreateThumbnailAtIndex(src, 0, opts as CFDictionary) else { return nil }
        return NSImage(cgImage: cg, size: .zero)
    }
}

// MARK: - View

private let brand = Color(red: 1.0, green: 0.427, blue: 0.314)   // the site's orange, #ff6d50

struct StatusPanelView: View {
    @ObservedObject var model: StatusPanelModel
    let run: (PanelCommand) -> Void

    private struct Mode { let action: ShortcutAction; let label: String; let symbol: String }
    private let modes: [Mode] = [
        Mode(action: .area, label: "Area", symbol: "rectangle.dashed"),
        Mode(action: .detect, label: "Detect", symbol: "viewfinder"),
        Mode(action: .window, label: "Window", symbol: "macwindow"),
        Mode(action: .fullscreen, label: "Screen", symbol: "display"),
        Mode(action: .scrolling, label: "Scrolling", symbol: "scroll"),
        Mode(action: .ocr, label: "Text", symbol: "text.viewfinder"),
        Mode(action: .previous, label: "Previous", symbol: "arrow.uturn.backward.square"),
        Mode(action: .timer, label: "Timer", symbol: "timer"),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            allInOne
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 4), spacing: 6) {
                ForEach(modes, id: \.action) { tile($0) }
            }
            section("Record")
            HStack(spacing: 6) {
                wideTile(id: "rec", symbol: "record.circle", label: "Screen", hint: model.shortcut(.record), tint: .red) { run(.shortcut(.record)) }
                wideTile(id: "gif", symbol: "rectangle.stack.badge.play", label: "GIF", hint: model.shortcut(.recordGIF), tint: .red) { run(.shortcut(.recordGIF)) }
            }
            if !model.recent.isEmpty { recentStrip }
            Divider().padding(.horizontal, -14)
            toggles
        }
        .padding(14)
        .frame(width: 340)
    }

    // MARK: pieces

    private var header: some View {
        HStack(spacing: 8) {
            Image(nsImage: ApertureGlyph.image()).renderingMode(.template).foregroundStyle(brand)
            Text("OpenShot Y").font(.system(size: 13, weight: .semibold))
            Spacer()
            iconButton("gearshape", help: "Settings…") { run(.settings) }
            Menu {
                Button("Open Image to Annotate…") { run(.openImage) }
                Button("Open Video to Trim…") { run(.openVideo) }
                Divider()
                Button("Restore Recently Closed") { run(.shortcut(.restoreQuickAccess)) }.disabled(!model.canRestore)
                Button("Close All Previews") { run(.closeAllPreviews) }
                Divider()
                Button("Tidy Desktop Screenshots…") { run(.tidyDesktop) }
                Button("Clean Up Old Captures…") { run(.cleanUp) }
                Divider()
                Button("About OpenShot-Y") { run(.about) }
                Button("Quit OpenShot-Y") { run(.quit) }
            } label: {
                Image(systemName: "ellipsis").font(.system(size: 13, weight: .semibold)).frame(width: 24, height: 22)
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .help("More")
        }
    }

    private var allInOne: some View {
        let hot = model.hovered == "aio"
        return Button { run(.shortcut(.allInOne)) } label: {
            HStack(spacing: 10) {
                Image(systemName: "square.grid.2x2.fill").font(.system(size: 17))
                VStack(alignment: .leading, spacing: 1) {
                    Text("All-in-One").font(.system(size: 13, weight: .semibold))
                    Text("Every mode from one crosshair").font(.system(size: 11)).opacity(0.85)
                }
                Spacer()
                keycap(model.shortcut(.allInOne), onBrand: true)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 12).padding(.vertical, 10)
            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(brand.opacity(hot ? 1 : 0.88)))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { model.hovered = $0 ? "aio" : (model.hovered == "aio" ? nil : model.hovered) }
    }

    private func tile(_ m: Mode) -> some View {
        let id = m.action.rawValue, hot = model.hovered == id
        return Button { run(.shortcut(m.action)) } label: {
            VStack(spacing: 5) {
                Image(systemName: m.symbol).font(.system(size: 18, weight: .regular))
                    .foregroundStyle(hot ? brand : .primary)
                    .frame(height: 22)
                Text(m.label).font(.system(size: 11, weight: .medium))
                Text(m.action == .timer ? "\(model.timerSeconds) s" : model.shortcut(m.action))
                    .font(.system(size: 9.5, design: .rounded)).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, minHeight: 72)
            .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Color.primary.opacity(hot ? 0.10 : 0.045)))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(m.action.title)
        .onHover { over in if over { model.hovered = id } else if model.hovered == id { model.hovered = nil } }
        .contextMenu {
            if m.action == .timer {
                ForEach([3, 5, 10], id: \.self) { s in Button("Capture Area in \(s) s") { run(.timer(s)) } }
            }
        }
    }

    private func wideTile(id: String, symbol: String, label: String, hint: String, tint: Color, action: @escaping () -> Void) -> some View {
        let hot = model.hovered == id
        return Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: symbol).font(.system(size: 15)).foregroundStyle(tint)
                Text(label).font(.system(size: 12, weight: .medium))
                Spacer()
                if !hint.isEmpty { Text(hint).font(.system(size: 10, design: .rounded)).foregroundStyle(.secondary) }
            }
            .padding(.horizontal, 10).frame(height: 34)
            .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Color.primary.opacity(hot ? 0.10 : 0.045)))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { over in if over { model.hovered = id } else if model.hovered == id { model.hovered = nil } }
    }

    private var recentStrip: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                section("Recent")
                Spacer()
                Button("All…") { run(.history) }.buttonStyle(.plain).font(.system(size: 11, weight: .medium)).foregroundStyle(brand)
            }
            HStack(spacing: 6) {
                ForEach(model.recent, id: \.self) { url in
                    let id = "r:" + url.path, hot = model.hovered == id
                    Button { run(.openHistoryItem(url)) } label: {
                        ZStack {
                            RoundedRectangle(cornerRadius: 7, style: .continuous).fill(Color.primary.opacity(0.06))
                            if let img = model.thumbs[url] {
                                Image(nsImage: img).resizable().aspectRatio(contentMode: .fill)
                                    .frame(width: 56, height: 40).clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                            }
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .strokeBorder(hot ? brand : Color.primary.opacity(0.12), lineWidth: hot ? 1.5 : 0.5)
                        }
                        .frame(width: 56, height: 40)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .help("Open in the editor")
                    .onHover { over in if over { model.hovered = id } else if model.hovered == id { model.hovered = nil } }
                    .contextMenu {
                        Button("Open in Editor") { run(.openHistoryItem(url)) }
                        Button("Copy") { run(.copyHistoryItem(url)) }
                        Button("Pin to Screen") { run(.pinHistoryItem(url)) }
                        Button("Show in Finder") { run(.revealHistoryItem(url)) }
                    }
                }
            }
        }
    }

    private var toggles: some View {
        VStack(spacing: 8) {
            toggleRow("Auto-Padding", symbol: "rectangle.center.inset.filled", isOn: Binding(
                get: { model.autoPad },
                set: { on in
                    model.autoPad = on
                    if on != Prefs.autoBalancePadding { UserDefaults.standard.set(on, forKey: "autoBalancePadding") }
                }))
            toggleRow("Hide Desktop Icons", symbol: "eye.slash", isOn: Binding(
                get: { model.hideIcons },
                set: { on in
                    model.hideIcons = on
                    if on != DesktopIconsHider.shared.isHidden { DesktopIconsHider.shared.toggle() }
                }))
            HStack(spacing: 8) {
                Image(systemName: "tray.and.arrow.down").frame(width: 18).foregroundStyle(.secondary)
                Text("After capture").font(.system(size: 12))
                Spacer()
                Picker("", selection: Binding(get: { model.after }, set: { model.after = $0; Prefs.afterCaptureAction = $0 })) {
                    ForEach(AfterCaptureAction.allCases) { Text($0.label).tag($0) }
                }
                .labelsHidden()
                .pickerStyle(.menu)
                .controlSize(.small)
                .fixedSize()
            }
        }
    }

    private func toggleRow(_ title: String, symbol: String, isOn: Binding<Bool>) -> some View {
        HStack(spacing: 8) {
            Image(systemName: symbol).frame(width: 18).foregroundStyle(.secondary)
            Text(title).font(.system(size: 12))
            Spacer()
            Toggle("", isOn: isOn).labelsHidden().toggleStyle(.switch).controlSize(.mini).tint(brand)
        }
    }

    private func section(_ title: String) -> some View {
        Text(title.uppercased()).font(.system(size: 10, weight: .semibold)).kerning(0.6).foregroundStyle(.secondary)
    }

    private func keycap(_ s: String, onBrand: Bool = false) -> some View {
        Text(s).font(.system(size: 11, weight: .medium, design: .rounded))
            .padding(.horizontal, 6).padding(.vertical, 2)
            .background(RoundedRectangle(cornerRadius: 5).fill(onBrand ? Color.white.opacity(0.22) : Color.primary.opacity(0.08)))
            .opacity(s.isEmpty ? 0 : 1)
    }

    private func iconButton(_ symbol: String, help: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 13)).frame(width: 24, height: 22).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(.secondary)
        .help(help)
    }
}
