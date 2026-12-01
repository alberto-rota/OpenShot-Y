import AppKit
import SwiftUI

/// Stack of floating preview cards in a bottom corner after each capture (CleanShot-style Quick Access).
@MainActor
final class QuickAccess {
    static let shared = QuickAccess()
    private var panels: [QuickAccessPanel] = []
    private var recentlyClosed: [CaptureItem] = []
    private var screen: NSScreen?
    private let maxPanels = 6

    var canRestore: Bool { !recentlyClosed.isEmpty }
    var isShowing: Bool { !panels.isEmpty }

    func show(_ item: CaptureItem) {
        if panels.isEmpty { screen = NSScreen.underMouse }
        recentlyClosed.removeAll { $0 === item }
        let panel = QuickAccessPanel(item: item, manager: self)
        panels.insert(panel, at: 0)
        while panels.count > maxPanels, let last = panels.last { dismiss(last, animated: false) }
        layout(animated: false, newPanel: panel)
        panel.orderFrontRegardless()
        layout(animated: true, newPanel: nil)
    }

    /// Re-opens the most recently dismissed preview.
    func restoreLast() {
        guard let item = recentlyClosed.popLast() else {
            Toast.show("Nothing to restore", symbol: "clock.arrow.circlepath")
            return
        }
        show(item)
    }

    func closeAll() {
        for p in panels { dismiss(p, animated: true) }
    }

    func dismiss(_ panel: QuickAccessPanel, animated: Bool = true) {
        guard panels.contains(where: { $0 === panel }) else { return }
        panel.cancelTimer()
        panels.removeAll { $0 === panel }
        recentlyClosed.append(panel.item)
        if recentlyClosed.count > 10 { recentlyClosed.removeFirst() }
        if animated {
            // Slide out toward the screen edge.
            var out = panel.frame
            let vf = (screen ?? NSScreen.underMouse).frame
            out.origin.x = Prefs.quickAccessOnRight ? vf.maxX + 10 : vf.minX - out.width - 10
            NSAnimationContext.runAnimationGroup({ ctx in
                ctx.duration = 0.2
                panel.animator().setFrame(out, display: true)
                panel.animator().alphaValue = 0
            }, completionHandler: { panel.orderOut(nil) })
        } else {
            panel.orderOut(nil)
        }
        layout(animated: true, newPanel: nil)
    }

    private func layout(animated: Bool, newPanel: QuickAccessPanel?) {
        let vf = (screen ?? NSScreen.main ?? NSScreen.underMouse).visibleFrame
        let right = Prefs.quickAccessOnRight
        var y = vf.minY + 20
        for p in panels {
            let x = right ? vf.maxX - 20 - p.frame.width : vf.minX + 20
            var target = CGRect(x: x, y: y, width: p.frame.width, height: p.frame.height)
            if p === newPanel {
                // Slide in from the screen edge.
                target.origin.x = right ? vf.maxX : vf.minX - p.frame.width
                p.setFrame(target, display: false)
            } else if animated {
                NSAnimationContext.runAnimationGroup { ctx in
                    ctx.duration = 0.25
                    ctx.timingFunction = CAMediaTimingFunction(name: .easeOut)
                    p.animator().setFrame(target, display: true)
                }
            } else {
                p.setFrame(target, display: true)
            }
            y += p.frame.height + 12
        }
    }
}

/// Hosting view that turns a horizontal trackpad swipe into "dismiss".
final class SwipeHostingView<Content: View>: NSHostingView<Content> {
    var onSwipe: (() -> Void)?
    private var accumulated: CGFloat = 0

    override func scrollWheel(with event: NSEvent) {
        guard event.hasPreciseScrollingDeltas else { super.scrollWheel(with: event); return }
        if event.phase == .began { accumulated = 0 }
        if abs(event.scrollingDeltaX) > abs(event.scrollingDeltaY) { accumulated += event.scrollingDeltaX }
        if abs(accumulated) > 70 {
            accumulated = 0
            onSwipe?()
        }
        if event.phase == .ended || event.phase == .cancelled { accumulated = 0 }
    }
}

final class QuickAccessPanel: NSPanel {
    let item: CaptureItem
    private weak var manager: QuickAccess?
    private var dismissTask: Task<Void, Never>?

    init(item: CaptureItem, manager: QuickAccess) {
        self.item = item
        self.manager = manager
        let k0 = Prefs.quickAccessSize
        let maxW: CGFloat = 300 * k0, maxH: CGFloat = 200 * k0
        let s = item.pointSize
        let k = min(maxW / max(s.width, 1), maxH / max(s.height, 1))
        let size = CGSize(width: max(170 * k0, (s.width * k).rounded()), height: max(110 * k0, (s.height * k).rounded()))
        super.init(contentRect: CGRect(origin: .zero, size: size),
                   styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        level = .statusBar
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]

        let actions = QuickAccessActions(
            copy: { [weak self] in self?.copy() },
            save: { [weak self] in self?.save() },
            saveAs: { [weak self] in self?.saveAs() },
            edit: { [weak self] in self?.edit() },
            pin: { [weak self] in self?.pin() },
            close: { [weak self] in self?.close() },
            hover: { [weak self] inside in self?.hover(inside) },
            dragURL: { [weak self] in self.flatMap { ImageFiles.dragURL(for: $0.item) } }
        )
        let host = SwipeHostingView(rootView: QuickAccessView(item: item, size: size, actions: actions))
        host.onSwipe = { [weak self] in self?.close() }
        contentView = host
        scheduleDismiss()
    }

    override var canBecomeKey: Bool { false }

    func cancelTimer() { dismissTask?.cancel() }

    private func scheduleDismiss() {
        dismissTask?.cancel()
        let t = Prefs.overlayTimeout
        guard t > 0 else { return }
        dismissTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(t))
            guard !Task.isCancelled, let self else { return }
            self.manager?.dismiss(self)
        }
    }

    private func hover(_ inside: Bool) {
        if inside { dismissTask?.cancel() } else { scheduleDismiss() }
    }

    private func copy() {
        Clipboard.copy(item)
        Toast.show("Copied to clipboard")
        manager?.dismiss(self)
    }

    private func save() {
        if let v = item.videoURL {
            NSWorkspace.shared.activateFileViewerSelecting([v])
        } else if let f = item.fileURL {
            NSWorkspace.shared.activateFileViewerSelecting([f])
        } else if ImageFiles.save(item, overwrite: false) != nil {
            Toast.show("Saved")
        }
        manager?.dismiss(self)
    }

    /// Save panel: a new name, folder, format and size, apart from the default save location.
    private func saveAs() {
        manager?.dismiss(self)
        ImageFiles.saveAs(item)
    }

    private func edit() {
        if let v = item.videoURL { VideoTrimmerController.open(v) } else { EditorWindowController.open(item) }
        manager?.dismiss(self)
    }

    private func pin() {
        PinWindow.pin(item)
        manager?.dismiss(self)
    }

    override func close() {
        manager?.dismiss(self)
    }
}

struct QuickAccessActions {
    let copy: () -> Void
    let save: () -> Void
    let saveAs: () -> Void
    let edit: () -> Void
    let pin: () -> Void
    let close: () -> Void
    let hover: (Bool) -> Void
    let dragURL: () -> URL?
}

struct QuickAccessView: View {
    let item: CaptureItem
    let size: CGSize
    let actions: QuickAccessActions
    // Hand-written State storage (no @State macro: the Command Line Tools lack the SwiftUIMacros plugin)
    private let _hovering = State(initialValue: false)
    private var hovering: Bool { get { _hovering.wrappedValue } nonmutating set { _hovering.wrappedValue = newValue } }

    var body: some View {
        ZStack {
            Image(nsImage: item.nsImage)
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(width: size.width, height: size.height)
                .clipped()

            if item.isVideo && !hovering {
                Image(systemName: "play.circle.fill").font(.system(size: 30)).foregroundStyle(.white.opacity(0.9))
            }

            if hovering {
                Color.black.opacity(0.45)
                VStack(spacing: 8) {
                    if !item.isVideo { pill("Save As…", action: actions.saveAs) }
                    pill("Copy", action: actions.copy)
                    pill(item.fileURL != nil || item.isVideo ? "Show in Finder" : "Save", action: actions.save)
                }
                VStack {
                    HStack {
                        circle("xmark", action: actions.close)
                        Spacer()
                        circle(item.isVideo ? "scissors" : "pencil", action: actions.edit)
                    }
                    Spacer()
                    HStack {
                        if !item.isVideo { circle("pin.fill", action: actions.pin) }
                        Spacer()
                    }
                }
                .padding(6)
            }
        }
        .frame(width: size.width, height: size.height)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(.white.opacity(0.35), lineWidth: 1))
        .contentShape(Rectangle())
        .onHover { inside in
            hovering = inside
            actions.hover(inside)
        }
        .onTapGesture(count: 2, perform: actions.edit)
        .onDrag {
            guard let url = actions.dragURL() else { return NSItemProvider() }
            return NSItemProvider(object: url as NSURL)
        }
    }

    private func pill(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.black)
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background(.white, in: Capsule())
        }
        .buttonStyle(.plain)
    }

    private func circle(_ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(.black)
                .frame(width: 22, height: 22)
                .background(.white, in: Circle())
        }
        .buttonStyle(.plain)
    }
}
