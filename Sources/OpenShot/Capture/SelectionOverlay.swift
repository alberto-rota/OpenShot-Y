import AppKit
import Carbon.HIToolbox
import SwiftUI

struct SelectionResult {
    let screen: NSScreen
    let displayID: CGDirectDisplayID
    let rect: CGRect            // display-local points, top-left origin
    let windowID: CGWindowID?
    let isFullDisplay: Bool
    let frozen: CGImage?        // frozen display image, if the screen was frozen
    var intent: ShortcutAction = .area   // what the user chose to do with the selection
    var padding: CGFloat? = nil          // auto-padding margin in pixels chosen with the scroll wheel; nil = automatic

    /// Crops the frozen display image to the selected rect.
    func croppedFrozen() -> CGImage? {
        guard let frozen else { return nil }
        let s = CGFloat(frozen.width) / screen.frame.width
        let px = CGRect(x: rect.minX * s, y: rect.minY * s, width: rect.width * s, height: rect.height * s).integral
        return frozen.cropping(to: px)
    }
}

final class OverlayWindow: NSWindow {
    let targetScreen: NSScreen

    init(screen: NSScreen) {
        targetScreen = screen
        super.init(contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: false)
        level = .screenSaver
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        ignoresMouseEvents = false   // explicit: receive clicks even over fully transparent pixels
        acceptsMouseMovedEvents = true
        isReleasedWhenClosed = false
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        setFrame(screen.frame, display: false)
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

/// State shared with the SwiftUI mode bar.
final class ModeBarModel: ObservableObject {
    @Published var intent: ShortcutAction = .area
    @Published var autoPad = false
    @Published var margin: CGFloat?      // custom auto-padding margin in points; nil = automatic
}

/// Fullscreen crosshair overlay on every display: area drag, window hover/click, magnifier,
/// an optional All-in-One mode bar, and a live preview of auto-padding.
@MainActor
final class SelectionOverlay {
    private static var active: SelectionOverlay?

    private var windows: [OverlayWindow] = []
    private var views: [SelectionView] = []
    private var frozen: [CGDirectDisplayID: CGImage] = [:]
    private var continuation: CheckedContinuation<SelectionResult?, Never>?
    private var keyMonitor: Any?
    private var escapeToken: Int?
    private var barHost: NSView?
    let barModel = ModeBarModel()
    let showsModeBar: Bool
    let timerSeconds: Int

    private(set) var intent: ShortcutAction
    private(set) var windowMode: Bool
    /// Auto-padding margin (points) the user picked with ⌥-scroll, −/+ or ↑↓ while dragging. It stays
    /// while moving between detected elements and between displays; nil = automatic.
    var customPadding: CGFloat? {
        didSet { barModel.margin = customPadding; views.forEach { $0.needsDisplay = true } }
    }
    private(set) var showsFrozen: Bool

    private init(intent: ShortcutAction, modeBar: Bool, timerSeconds: Int) {
        self.intent = intent
        self.windowMode = intent.prefersWindowMode
        self.showsModeBar = modeBar
        self.timerSeconds = timerSeconds
        self.showsFrozen = !intent.isLive
    }

    /// - Parameters:
    ///   - intent: the capture mode to start in.
    ///   - freeze: show a frozen frame of the screen while selecting (screenshot modes only).
    ///   - modeBar: show the All-in-One bar so the mode can be changed before capturing.
    static func select(intent: ShortcutAction, freeze: Bool, modeBar: Bool = false,
                       timerSeconds: Int = Prefs.selfTimerSeconds) async -> SelectionResult? {
        guard active == nil else { return nil }
        let frozen = (freeze && !intent.isLive) ? await ScreenCapture.captureAllDisplays() : [:]
        let windowList = ScreenCapture.onScreenWindows()
        let overlay = SelectionOverlay(intent: intent, modeBar: modeBar, timerSeconds: timerSeconds)
        active = overlay
        let result = await withCheckedContinuation { (cont: CheckedContinuation<SelectionResult?, Never>) in
            overlay.continuation = cont
            overlay.show(frozen: frozen, windowList: windowList)
        }
        active = nil
        return result
    }

    private func show(frozen: [CGDirectDisplayID: CGImage], windowList: [WindowInfo]) {
        self.frozen = frozen
        for screen in NSScreen.screens {
            let w = OverlayWindow(screen: screen)
            let v = SelectionView(frame: CGRect(origin: .zero, size: screen.frame.size),
                                  screen: screen,
                                  frozen: frozen[screen.displayID],
                                  windowList: windowList,
                                  overlay: self)
            w.contentView = v
            windows.append(w)
            views.append(v)
            w.orderFrontRegardless()
        }
        NSApp.activate()
        let under = NSScreen.underMouse
        let keyWindow = windows.first { $0.targetScreen == under } ?? windows.first
        keyWindow?.makeKeyAndOrderFront(nil)
        if let v = keyWindow?.contentView { keyWindow?.makeFirstResponder(v) }
        NSCursor.crosshair.set()

        barModel.intent = intent
        barModel.autoPad = Prefs.autoBalancePadding
        if showsModeBar, let v = keyWindow?.contentView as? SelectionView { installModeBar(in: v) }
        views.forEach { $0.intentChanged() }
        refreshViews()

        escapeToken = HotKeyManager.shared.claimEscape { [weak self] in self?.complete(nil) }
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            MainActor.assumeIsolated {
                guard let self else { return event }
                return self.handleKey(event) ? nil : event
            }
        }

        // Without a frozen frame, take a silent snapshot (this app's windows are excluded) so the
        // auto-padding preview can analyse what is under the selection.
        if frozen.isEmpty {
            Task { [weak self] in
                let shots = await ScreenCapture.captureAllDisplays()
                guard let self, self.continuation != nil else { return }
                for v in self.views { v.analysisImage = shots[v.screenID] }
            }
        }
    }

    private func installModeBar(in view: SelectionView) {
        let bar = ModeBar(model: barModel, select: { [weak self] in self?.setIntent($0) },
                          toggleAutoPad: { [weak self] in self?.toggleAutoPad() })
        let host = NSHostingView(rootView: bar)
        let size = host.fittingSize
        host.frame = CGRect(x: (view.bounds.width - size.width) / 2, y: view.bounds.height - size.height - 70,
                            width: size.width, height: size.height)
        view.addSubview(host)
        barHost = host
    }

    func setBarHidden(_ hidden: Bool) {
        barHost?.isHidden = hidden
    }

    // MARK: Modes

    func setIntent(_ new: ShortcutAction) {
        guard new.isCaptureMode else { return }
        if new == .fullscreen {
            completeFullDisplay(intent: .fullscreen)
            return
        }
        intent = new
        windowMode = new.prefersWindowMode
        showsFrozen = !new.isLive
        barModel.intent = new
        views.forEach { $0.intentChanged() }
        refreshViews()
    }

    func toggleAutoPad() {
        let on = !Prefs.autoBalancePadding
        UserDefaults.standard.set(on, forKey: "autoBalancePadding")
        barModel.autoPad = on
        views.forEach { $0.autoPadChanged() }
    }

    private func refreshViews() {
        views.forEach { $0.refreshHover(); $0.needsDisplay = true }
    }

    var hint: String {
        let store = ShortcutStore.shared
        let sw = store.overlayKey(.switchMode).display
        let full = store.overlayKey(.fullDisplay).display
        let pad = store.overlayKey(.autoPad).display
        var parts: [String]
        switch intent {
        case .window: parts = ["Click a window", "\(sw): area mode", "\(full): full display"]
        case .detect:
            parts = ["Point at something", "scroll or ↑↓: bigger / smaller", "click: capture", "drag: custom area",
                     "\(pad): auto-padding \(Prefs.autoBalancePadding ? "on" : "off")"]
            if Prefs.autoBalancePadding { parts.insert("⌥-scroll or −/+: margin", at: 2) }
        case .scrolling: parts = ["Select the area that scrolls"]
        case .timer: parts = ["Select an area for the \(timerSeconds) s timer", "\(sw): window", "\(full): full display"]
        case .ocr: parts = ["Select text to copy", "\(full): full display"]
        case .record, .recordGIF:
            parts = ["Drag an area or click a window to record" + (intent == .recordGIF ? " a GIF" : ""), "\(full): full display"]
        default:
            parts = ["Drag to select", "\(sw): window mode", "\(full): full display",
                     "\(pad): auto-padding \(Prefs.autoBalancePadding ? "on" : "off")"]
            if Prefs.autoBalancePadding { parts.append("scroll or −/+ while dragging: margin") }
        }
        if showsModeBar { parts.append("1–\(ShortcutAction.captureModes.count): mode") }
        parts.append("Esc: cancel")
        return parts.joined(separator: " · ")
    }

    // MARK: Keys

    private func handleKey(_ e: NSEvent) -> Bool {
        let store = ShortcutStore.shared
        let code = Int(e.keyCode)
        if code == kVK_Escape { complete(nil); return true }

        if showsModeBar {
            let modes = ShortcutAction.captureModes
            if let c = e.charactersIgnoringModifiers, let d = Int(c), (1...modes.count).contains(d),
               e.modifierFlags.intersection([.command, .option, .control]).isEmpty {
                setIntent(modes[d - 1])
                return true
            }
            if code == kVK_LeftArrow || code == kVK_RightArrow || code == kVK_Tab {
                let back = code == kVK_LeftArrow || (code == kVK_Tab && e.modifierFlags.contains(.shift))
                let i = modes.firstIndex(of: intent) ?? 0
                var next = (i + (back ? modes.count - 1 : 1)) % modes.count
                if modes[next] == .fullscreen { next = (next + (back ? modes.count - 1 : 1)) % modes.count }   // skip: it captures at once
                setIntent(modes[next])
                return true
            }
        }
        if code == kVK_UpArrow || code == kVK_DownArrow {
            let up = code == kVK_UpArrow
            let step: CGFloat = (up ? 1 : -1) * (e.modifierFlags.contains(.shift) ? 16 : 4)
            if let v = views.first(where: { $0.isDragging }) {
                v.adjustPadding(by: step)
            } else if intent == .detect, e.modifierFlags.contains(.option) {
                activePadView?.adjustPadding(by: step)
            } else if intent == .detect {
                views.forEach { $0.stepDetect(up ? 1 : -1) }
            }
            return true
        }
        if store.overlayKey(.switchMode).matches(e) {
            guard intent.allowsWindowPick else { return true }
            if showsModeBar, intent == .area || intent == .window {
                setIntent(intent == .area ? .window : .area)
            } else {
                windowMode.toggle()
                refreshViews()
            }
            return true
        }
        if store.overlayKey(.fullDisplay).matches(e) {
            if intent.allowsFullDisplay { completeFullDisplay(intent: intent) }
            return true
        }
        if store.overlayKey(.autoPad).matches(e) {
            toggleAutoPad()
            return true
        }
        // Margin keys: − / + (= without shift) adjust, Delete goes back to the automatic margin.
        if intent.supportsAutoPad, Prefs.autoBalancePadding,
           e.modifierFlags.intersection([.command, .control]).isEmpty {
            let big = e.modifierFlags.contains(.shift) || e.modifierFlags.contains(.option)
            switch code {
            case kVK_ANSI_Minus, kVK_ANSI_KeypadMinus:
                activePadView?.adjustPadding(by: big ? -16 : -4); return true
            case kVK_ANSI_Equal, kVK_ANSI_KeypadPlus:
                activePadView?.adjustPadding(by: big ? 16 : 4); return true
            case kVK_Delete, kVK_ForwardDelete:
                customPadding = nil; return true
            default: break
            }
        }
        return false
    }

    /// The view whose selection or detected element the margin keys act on.
    private var activePadView: SelectionView? {
        views.first { $0.isDragging } ?? views.first { $0.screenID == NSScreen.underMouse.displayID } ?? views.first
    }

    // MARK: Completion

    private func frozenFor(_ id: CGDirectDisplayID) -> CGImage? { showsFrozen ? frozen[id] : nil }

    private func completeFullDisplay(intent: ShortcutAction) {
        let screen = NSScreen.underMouse
        complete(SelectionResult(screen: screen, displayID: screen.displayID,
                                 rect: CGRect(origin: .zero, size: screen.frame.size),
                                 windowID: nil, isFullDisplay: true, frozen: frozenFor(screen.displayID), intent: intent))
    }

    func finishArea(screen: NSScreen, rect: CGRect, padding: CGFloat? = nil) {
        complete(SelectionResult(screen: screen, displayID: screen.displayID, rect: rect,
                                 windowID: nil, isFullDisplay: false, frozen: frozenFor(screen.displayID), intent: intent,
                                 padding: padding))
    }

    func finishWindow(screen: NSScreen, id: CGWindowID, rect: CGRect) {
        // A window click in area mode means "window screenshot".
        let resolved: ShortcutAction = (intent == .area || intent == .detect) ? .window : intent
        complete(SelectionResult(screen: screen, displayID: screen.displayID, rect: rect,
                                 windowID: id, isFullDisplay: false, frozen: frozenFor(screen.displayID), intent: resolved))
    }

    private func complete(_ result: SelectionResult?) {
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
        keyMonitor = nil
        if let escapeToken { HotKeyManager.shared.releaseEscape(escapeToken) }
        escapeToken = nil
        windows.forEach { $0.orderOut(nil) }
        windows.removeAll()
        views.removeAll()
        barHost = nil
        NSCursor.arrow.set()
        let cont = continuation
        continuation = nil
        cont?.resume(returning: result)
    }
}

// MARK: - Mode bar

struct ModeBar: View {
    @ObservedObject var model: ModeBarModel
    let select: (ShortcutAction) -> Void
    let toggleAutoPad: () -> Void

    var body: some View {
        HStack(spacing: 4) {
            ForEach(Array(PickerOption.all.enumerated()), id: \.element.id) { i, opt in
                let selected = model.intent == opt.action
                VStack(spacing: 4) {
                    Image(systemName: opt.symbol)
                        .font(.system(size: 17, weight: .medium))
                        .frame(height: 20)
                    Text(opt.label).font(.system(size: 10.5, weight: .medium))
                }
                .frame(width: 60, height: 54)
                .foregroundStyle(selected ? Color.white : Color.primary)
                .background(selected ? Color.accentColor : Color.clear, in: RoundedRectangle(cornerRadius: 9))
                .overlay(alignment: .topTrailing) {
                    Text("\(i + 1)")
                        .font(.system(size: 8.5, weight: .semibold).monospacedDigit())
                        .foregroundStyle(selected ? Color.white.opacity(0.8) : Color.secondary)
                        .padding(4)
                }
                .contentShape(Rectangle())
                .onTapGesture { select(opt.action) }
                .help(opt.action.title)
            }
            Divider().frame(height: 36).padding(.horizontal, 4)
            Button(action: toggleAutoPad) {
                VStack(spacing: 4) {
                    Image(systemName: "rectangle.center.inset.filled")
                        .font(.system(size: 17, weight: .medium))
                        .frame(height: 20)
                    Text(model.margin.map { "\(Int($0)) pt" } ?? "Auto-pad").font(.system(size: 10.5, weight: .medium).monospacedDigit())
                }
                .frame(width: 64, height: 54)
                .foregroundStyle(model.autoPad ? Color.accentColor : Color.secondary)
                .background(model.autoPad ? Color.accentColor.opacity(0.14) : Color.clear, in: RoundedRectangle(cornerRadius: 9))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .opacity(model.intent.supportsAutoPad ? 1 : 0.35)
            .help("Equal margins around the content of area and detect captures. Change the margin with ⌥-scroll or −/+ (scroll while dragging); Delete resets it.")
        }
        .padding(7)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.primary.opacity(0.08), lineWidth: 1))
        .animation(.easeOut(duration: 0.12), value: model.intent)
        .environment(\.colorScheme, .dark)
    }
}

// MARK: - View

final class SelectionView: NSView {
    private let screen: NSScreen
    private let frozen: CGImage?
    private let frozenImage: NSImage?
    private let windowRects: [(id: CGWindowID, rect: CGRect, pid: pid_t)]   // view-local, front-to-back
    private weak var overlay: SelectionOverlay?
    var screenID: CGDirectDisplayID { screen.displayID }

    private var mouse: CGPoint?
    private var dragStart: CGPoint?
    private var selection: CGRect?
    private var hovered: (id: CGWindowID, rect: CGRect, pid: pid_t)?

    // Auto-padding preview
    private struct PadPreview {
        let selection: CGRect
        let content: CGRect?     // view points
        let padding: CGFloat     // automatic margin, view points
        let scale: CGFloat       // pixels per point of the analysed image
        let message: String?
    }
    var analysisImage: CGImage? {
        didSet { if analysisImage != nil, overlay?.intent == .detect, let m = mouse { requestDetect(at: m) } }
    }
    private var padPreview: PadPreview?

    // Detect mode
    private var detector: RegionDetector?
    private var detectBusy = false
    private var detectPending: CGPoint?
    private var detectCandidates: [DetectCandidate] = []
    private var detectIndex = 0
    private static var preferredKind: String?   // the size the user last scrolled to, kept while moving
    private var detectStepped = false            // the current candidate was scrolled to, not picked automatically
    private var scrollAccumulator: CGFloat = 0
    var isDragging: Bool { selection != nil }
    var detectCandidateCount: Int { detectCandidates.count }
    private var padBusy = false
    private var padPending: CGRect?

    init(frame: CGRect, screen: NSScreen, frozen: CGImage?, windowList: [WindowInfo], overlay: SelectionOverlay) {
        self.screen = screen
        self.frozen = frozen
        self.frozenImage = frozen.map { NSImage(cgImage: $0, size: frame.size) }
        self.analysisImage = frozen
        self.overlay = overlay
        let cg = screen.cgFrame
        let local = CGRect(origin: .zero, size: frame.size)
        self.windowRects = windowList.compactMap { w -> (id: CGWindowID, rect: CGRect, pid: pid_t)? in
            let r = w.frame.offsetBy(dx: -cg.minX, dy: -cg.minY)
            return r.intersects(local) ? (w.id, r, w.pid) : nil
        }
        super.init(frame: frame)
        let p = NSEvent.mouseLocation
        if NSMouseInRect(p, screen.frame, false) {
            mouse = CGPoint(x: p.x - screen.frame.minX, y: screen.frame.maxY - p.y)
            refreshHover()
        }
    }

    required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(rect: bounds,
                                       options: [.mouseMoved, .mouseEnteredAndExited, .activeAlways, .inVisibleRect, .cursorUpdate],
                                       owner: self, userInfo: nil))
    }

    override func resetCursorRects() { addCursorRect(bounds, cursor: .crosshair) }
    override func cursorUpdate(with event: NSEvent) { NSCursor.crosshair.set() }

    private var showsFrozen: Bool { (overlay?.showsFrozen ?? true) && frozenImage != nil }
    private var autoPadActive: Bool {
        guard let overlay else { return false }
        return overlay.intent.supportsAutoPad && !overlay.windowMode && Prefs.autoBalancePadding
    }

    func refreshHover() {
        guard let overlay, overlay.windowMode, overlay.intent.allowsWindowPick, let m = mouse else { hovered = nil; return }
        hovered = windowRects.first { $0.rect.contains(m) }
    }

    func autoPadChanged() {
        padPreview = nil
        if let t = padTarget { requestPadPreview(t) }
        needsDisplay = true
    }

    /// The rect auto-padding is previewed for: the dragged selection, or the area around the detected element.
    private var padTarget: CGRect? {
        guard autoPadActive else { return nil }
        if let sel = selection { return sel.width >= 8 && sel.height >= 8 ? sel : nil }
        guard overlay?.intent == .detect, dragStart == nil, let c = currentCandidate, c.windowID == nil else { return nil }
        return Self.detectPadRect(c.rect, in: bounds)
    }

    /// A detected element is tight around its content; a little room around it lets the analysis see the background.
    private static func detectPadRect(_ r: CGRect, in bounds: CGRect) -> CGRect {
        r.insetBy(dx: -6, dy: -6).intersection(bounds).integral
    }

    /// The pad preview, if it belongs to what is on screen now.
    private var livePadPreview: PadPreview? {
        guard let p = padPreview, let t = padTarget else { return nil }
        return (selection != nil || p.selection == t) ? p : nil
    }

    private func point(_ e: NSEvent) -> CGPoint { convert(e.locationInWindow, from: nil) }

    override func mouseMoved(with event: NSEvent) {
        mouse = point(event)
        if overlay?.intent == .detect, let m = mouse { requestDetect(at: m) }
        refreshHover()
        NSCursor.crosshair.set()
        needsDisplay = true
    }

    override func mouseExited(with event: NSEvent) {
        mouse = nil
        hovered = nil
        needsDisplay = true
    }

    override func mouseDown(with event: NSEvent) {
        let p = point(event)
        dragStart = p
        mouse = p
        selection = nil
        padPreview = nil
    }

    override func mouseDragged(with event: NSEvent) {
        guard let start = dragStart else { return }
        let p = point(event)
        mouse = p
        var w = p.x - start.x
        var h = p.y - start.y
        if event.modifierFlags.contains(.shift) {
            let side = max(abs(w), abs(h))
            w = side * (w < 0 ? -1 : 1)
            h = side * (h < 0 ? -1 : 1)
        }
        let r = CGRect(x: min(start.x, start.x + w), y: min(start.y, start.y + h), width: abs(w), height: abs(h))
        selection = r.intersection(bounds)
        overlay?.setBarHidden(true)
        if let t = padTarget { requestPadPreview(t) }
        needsDisplay = true
    }

    override func mouseUp(with event: NSEvent) {
        let sel = selection
        dragStart = nil
        selection = nil
        padPreview = nil
        guard let overlay else { return }
        overlay.setBarHidden(false)
        if let sel, sel.width >= 4, sel.height >= 4 {
            overlay.finishArea(screen: screen, rect: sel.integral, padding: chosenPadding)
        } else if overlay.intent == .detect, let c = currentCandidate {
            if let id = c.windowID {
                overlay.finishWindow(screen: screen, id: id, rect: c.rect)
            } else if let p = livePadPreview, p.content != nil {
                overlay.finishArea(screen: screen, rect: p.selection, padding: chosenPadding)
            } else {
                overlay.finishArea(screen: screen, rect: c.rect)
            }
        } else if overlay.windowMode, let h = hovered {
            overlay.finishWindow(screen: screen, id: h.id, rect: h.rect.intersection(bounds))
        }
        needsDisplay = true
    }

    // MARK: Auto-padding preview

    /// Analyses the pixels under the selection off the main thread; drags faster than the analysis coalesce.
    private func requestPadPreview(_ rect: CGRect) {
        guard let img = analysisImage else { return }
        if selection == nil, padPreview?.selection == rect { return }   // already analysed this element
        if padBusy { padPending = rect; return }
        padBusy = true
        let s = CGFloat(img.width) / bounds.width
        let px = CGRect(x: rect.minX * s, y: rect.minY * s, width: rect.width * s, height: rect.height * s).integral
        DispatchQueue.global(qos: .userInteractive).async { [weak self] in
            let result = img.cropping(to: px).map { AutoPadding.analyze($0, minPadding: 16 * s) }
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    guard let self else { return }
                    self.padBusy = false
                    if self.padTarget != nil {
                        self.padPreview = Self.preview(result, selection: rect, scale: s)
                        self.needsDisplay = true
                    }
                    if let next = self.padPending {
                        self.padPending = nil
                        if let t = self.padTarget, t == next || self.selection != nil { self.requestPadPreview(next) }
                    }
                }
            }
        }
    }

    private static func preview(_ result: Swift.Result<AutoPadding.Analysis, AutoPadding.Failure>?, selection: CGRect, scale s: CGFloat) -> PadPreview {
        switch result {
        case .success(let a)?:
            let content = CGRect(x: selection.minX + a.content.minX / s, y: selection.minY + a.content.minY / s,
                                 width: a.content.width / s, height: a.content.height / s)
            return PadPreview(selection: selection, content: content, padding: a.padding / s, scale: s, message: nil)
        case .failure(let f)?:
            let msg = f == .nonUniformBackground ? "Auto-pad: background isn't solid here" : "Auto-pad: nothing to pad"
            return PadPreview(selection: selection, content: nil, padding: 0, scale: s, message: msg)
        case nil:
            return PadPreview(selection: selection, content: nil, padding: 0, scale: s, message: nil)
        }
    }

    /// Margin (points) currently shown: the user's margin, or the automatic one.
    private var effectivePadding: CGFloat? {
        guard let p = livePadPreview, p.content != nil else { return nil }
        return max(0, (overlay?.customPadding ?? p.padding).rounded())
    }

    /// Margin in pixels to apply, only when the user picked one.
    private var chosenPadding: CGFloat? {
        guard autoPadActive, overlay?.customPadding != nil, let pts = effectivePadding else { return nil }
        return pts * screen.backingScaleFactor
    }

    func adjustPadding(by points: CGFloat) {
        guard autoPadActive, let overlay else { return }
        let base = overlay.customPadding ?? livePadPreview?.padding ?? 16
        overlay.customPadding = max(0, min(400, (base + points).rounded()))
    }

    // MARK: Scroll wheel

    override func scrollWheel(with event: NSEvent) {
        let precise = event.hasPreciseScrollingDeltas
        let dy = event.scrollingDeltaY * (precise ? 1 : 10)
        if isDragging {
            adjustPadding(by: dy * (precise ? 0.25 : 0.4))
            return
        }
        guard overlay?.intent == .detect else { return }
        // ⌥-scroll (or a sideways trackpad swipe) changes the margin; plain scroll keeps resizing the detected area.
        let dx = event.scrollingDeltaX * (precise ? 1 : 10)
        if event.modifierFlags.contains(.option) || (precise && abs(dx) > abs(dy) * 2) {
            let d = event.modifierFlags.contains(.option) ? (dy != 0 ? dy : dx) : -dx
            adjustPadding(by: d * (precise ? 0.25 : 0.4))
            return
        }
        // Trackpads send many small deltas: step one size per ~24 points of scrolling.
        scrollAccumulator += dy
        if abs(scrollAccumulator) >= 24 {
            stepDetect(scrollAccumulator > 0 ? 1 : -1)
            scrollAccumulator = 0
        }
        if event.phase == .ended || event.momentumPhase == .ended { scrollAccumulator = 0 }
    }

    // MARK: Detect mode

    private var currentCandidate: DetectCandidate? {
        detectCandidates.indices.contains(detectIndex) ? detectCandidates[detectIndex] : nil
    }

    func intentChanged() {
        detectCandidates = []
        detectStepped = false
        if overlay?.intent == .detect, let m = mouse { requestDetect(at: m) }
        needsDisplay = true
    }

    /// Positive = bigger.
    func stepDetect(_ delta: Int) {
        guard !detectCandidates.isEmpty else { return }
        detectIndex = max(0, min(detectCandidates.count - 1, detectIndex + delta))
        Self.preferredKind = detectCandidates[detectIndex].kind
        detectStepped = true
        if let t = padTarget { requestPadPreview(t) }
        needsDisplay = true
    }

    private func requestDetect(at p: CGPoint) {
        guard let img = analysisImage else { return }
        if detectBusy { detectPending = p; return }
        detectBusy = true
        let size = bounds.size
        let origin = screen.cgFrame.origin
        let wins = windowRects.map { RegionDetector.Window(id: $0.id, rect: $0.rect, pid: $0.pid) }
        let existing = detector
        DispatchQueue.global(qos: .userInteractive).async { [weak self] in
            let det = existing ?? RegionDetector(image: img, displaySize: size, screenOrigin: origin, windows: wins)
            let list = det?.candidates(at: p) ?? []
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    guard let self else { return }
                    self.detectBusy = false
                    if self.detector == nil { self.detector = det }
                    self.applyCandidates(list)
                    if let next = self.detectPending {
                        self.detectPending = nil
                        self.requestDetect(at: next)
                    }
                }
            }
        }
    }

    private func applyCandidates(_ list: [DetectCandidate]) {
        guard overlay?.intent == .detect else { return }
        let previous = currentCandidate
        detectCandidates = list
        // Keep the current candidate only if the user scrolled to it. An automatic pick made on the way in
        // (the pointer often crosses a panel's empty space first) would otherwise stick as the pointer moves
        // onto a line inside that panel, since the panel is still one of the candidates there.
        if detectStepped, let prev = previous, let same = list.firstIndex(of: prev) {
            detectIndex = same                                     // still over the size the user picked
        } else if let kind = Self.preferredKind, let i = list.firstIndex(where: { $0.kind == kind }) {
            detectIndex = i                                        // keep the size the user picked
        } else {
            // Default: a paragraph-sized suggestion, not single words and not the whole window.
            detectIndex = list.firstIndex { $0.rect.width * $0.rect.height >= 5000 && $0.rect.width >= 80 } ?? max(0, list.count - 1)
        }
        if let t = padTarget { requestPadPreview(t) }
        needsDisplay = true
    }

    // MARK: Drawing

    override func draw(_ dirtyRect: NSRect) {
        if showsFrozen, let frozenImage {
            frozenImage.draw(in: bounds, from: .zero, operation: .copy, fraction: 1, respectFlipped: true, hints: nil)
        } else {
            NSColor.clear.setFill()
            bounds.fill(using: .copy)
        }

        let windowMode = (overlay?.windowMode ?? false) && (overlay?.intent.allowsWindowPick ?? true)
        let detectRect: CGRect? = (overlay?.intent == .detect && dragStart == nil) ? currentCandidate?.rect : nil
        let hole: CGRect? = selection ?? detectRect ?? ((windowMode && dragStart == nil) ? hovered?.rect.intersection(bounds) : nil)

        let pad = livePadPreview
        let output: CGRect? = {
            guard hole != nil, let content = pad?.content, let m = effectivePadding else { return nil }
            return content.insetBy(dx: -m, dy: -m)
        }()

        // The margin auto-padding adds is left undimmed too, so the bright area is what the capture will look like.
        let dim = NSBezierPath(rect: bounds)
        if let hole {
            dim.append(NSBezierPath(rect: output.map { $0.union(hole) } ?? hole))
            dim.windingRule = .evenOdd
        }
        NSColor.black.withAlphaComponent(0.35).setFill()
        dim.fill()

        if let hole {
            if selection == nil {
                NSColor.systemBlue.withAlphaComponent(0.18).setFill()
                NSBezierPath(rect: hole).fill()
            }
            NSColor.white.setStroke()
            let border = NSBezierPath(rect: hole.insetBy(dx: 0.5, dy: 0.5))
            border.lineWidth = 1
            border.stroke()

            if let output {
                // The frame the capture will have.
                NSColor.controlAccentColor.setStroke()
                let o = NSBezierPath(roundedRect: output.insetBy(dx: -0.5, dy: -0.5), xRadius: 2, yRadius: 2)
                o.lineWidth = 2
                o.stroke()
            }

            let s = screen.backingScaleFactor
            var label = "\(Int(hole.width * s)) × \(Int(hole.height * s))"
            if let output, let m = effectivePadding {
                let px = output.size.applying(CGAffineTransform(scaleX: s, y: s))
                let custom = overlay?.customPadding != nil
                let how = detectRect != nil ? "⌥-scroll or −/+ to adjust" : "scroll to adjust"
                label = "\(Int(px.width.rounded())) × \(Int(px.height.rounded())) · \(Int(m)) pt margin" + (custom ? " · Delete: auto" : " (auto) · \(how)")
                if let c = detectRect.flatMap({ _ in currentCandidate }) {
                    label = "\(c.kind) · \(detectIndex + 1)/\(detectCandidates.count)  ·  " + label
                }
            } else if let msg = pad?.message {
                label += " · \(msg)"
            } else if let c = detectRect.flatMap({ _ in currentCandidate }) {
                label = "\(c.kind) · \(Int(c.rect.width * s)) × \(Int(c.rect.height * s))  ·  \(detectIndex + 1)/\(detectCandidates.count)  ·  scroll ↕"
            }
            let anchor = output.map { $0.union(hole) } ?? hole
            var p = CGPoint(x: anchor.minX, y: anchor.maxY + 6)
            if p.y + 22 > bounds.maxY { p.y = hole.maxY - 28; p.x = hole.minX + 6 }
            drawPill(label, at: p)
        } else if let m = mouse, !windowMode {
            // Crosshair guide lines.
            NSColor.white.withAlphaComponent(0.5).setStroke()
            let path = NSBezierPath()
            path.move(to: CGPoint(x: bounds.minX, y: m.y + 0.5)); path.line(to: CGPoint(x: bounds.maxX, y: m.y + 0.5))
            path.move(to: CGPoint(x: m.x + 0.5, y: bounds.minY)); path.line(to: CGPoint(x: m.x + 0.5, y: bounds.maxY))
            path.lineWidth = 1
            path.stroke()
        }

        if let m = mouse, showsFrozen, detectRect == nil, !(windowMode && dragStart == nil && hovered != nil) {
            drawMagnifier(at: m)
        }

        if selection == nil, let overlay, mouse != nil {
            let mode = overlay.intent.title
            let text = "\(mode) · \(overlay.hint)"
            let font = NSFont.systemFont(ofSize: 13, weight: .medium)
            let size = (text as NSString).size(withAttributes: [.font: font])
            drawPill(text, at: CGPoint(x: bounds.midX - size.width / 2, y: 40), font: font)
        }
    }

    private func drawPill(_ text: String, at p: CGPoint, font: NSFont = .monospacedDigitSystemFont(ofSize: 12, weight: .medium)) {
        let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: NSColor.white]
        let str = text as NSString
        let size = str.size(withAttributes: attrs)
        let box = CGRect(x: p.x, y: p.y, width: size.width + 14, height: size.height + 6)
        NSColor.black.withAlphaComponent(0.75).setFill()
        NSBezierPath(roundedRect: box, xRadius: 5, yRadius: 5).fill()
        str.draw(at: CGPoint(x: box.minX + 7, y: box.minY + 3), withAttributes: attrs)
    }

    private func drawMagnifier(at m: CGPoint) {
        guard let frozen, let ctx = NSGraphicsContext.current else { return }
        let s = CGFloat(frozen.width) / bounds.width
        let pixels = 15
        let px = Int(m.x * s), py = Int(m.y * s)
        let src = CGRect(x: px - pixels / 2, y: py - pixels / 2, width: pixels, height: pixels)
        let imageBounds = CGRect(x: 0, y: 0, width: frozen.width, height: frozen.height)
        let actual = src.intersection(imageBounds)
        guard !actual.isEmpty, let crop = frozen.cropping(to: actual) else { return }

        let size: CGFloat = 120
        let cell = size / CGFloat(pixels)
        var origin = CGPoint(x: m.x + 20, y: m.y + 20)
        if origin.x + size > bounds.maxX { origin.x = m.x - 20 - size }
        if origin.y + size + 28 > bounds.maxY { origin.y = m.y - 20 - size - 28 }
        let r = CGRect(origin: origin, size: CGSize(width: size, height: size))

        NSGraphicsContext.saveGraphicsState()
        let clip = NSBezierPath(roundedRect: r, xRadius: 10, yRadius: 10)
        clip.addClip()
        NSColor.black.setFill()
        r.fill()
        ctx.imageInterpolation = .none
        let drawRect = CGRect(x: r.minX + (actual.minX - src.minX) * cell,
                              y: r.minY + (actual.minY - src.minY) * cell,
                              width: actual.width * cell, height: actual.height * cell)
        NSImage(cgImage: crop, size: .zero).draw(in: drawRect, from: .zero, operation: .copy, fraction: 1, respectFlipped: true, hints: nil)
        let center = CGRect(x: r.minX + CGFloat(pixels / 2) * cell, y: r.minY + CGFloat(pixels / 2) * cell, width: cell, height: cell)
        NSColor.white.setStroke()
        let c = NSBezierPath(rect: center)
        c.lineWidth = 1.5
        c.stroke()
        NSGraphicsContext.restoreGraphicsState()

        NSColor.white.withAlphaComponent(0.9).setStroke()
        clip.lineWidth = 2
        clip.stroke()
        drawPill("\(Int(m.x)), \(Int(m.y))", at: CGPoint(x: r.minX, y: r.maxY + 6))
    }
}

#if SELFTEST
extension SelectionOverlay {
    /// Renders the overlay for one screen off-screen, with a simulated drag from `from` to `to` (view points).
    static func renderForTest(screen: NSScreen, frozen: CGImage, from: CGPoint, to: CGPoint,
                              intent: ShortcutAction = .area, steps: [Int] = [], padSteps: Int = 0,
                              windows: [WindowInfo] = []) async -> [NSBitmapImageRep] {
        let overlay = SelectionOverlay(intent: intent, modeBar: true, timerSeconds: 5)
        overlay.frozen = [screen.displayID: frozen]
        let size = screen.frame.size
        let window = NSWindow(contentRect: CGRect(origin: .zero, size: size), styleMask: .borderless, backing: .buffered, defer: false)
        let view = SelectionView(frame: CGRect(origin: .zero, size: size), screen: screen, frozen: frozen, windowList: windows, overlay: overlay)
        window.contentView = view
        overlay.views = [view]
        overlay.barModel.intent = intent
        overlay.barModel.autoPad = Prefs.autoBalancePadding
        overlay.installModeBar(in: view)
        func event(_ type: NSEvent.EventType, _ p: CGPoint) -> NSEvent {
            NSEvent.mouseEvent(with: type, location: CGPoint(x: p.x, y: size.height - p.y), modifierFlags: [], timestamp: 0,
                               windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
        }
        func snap() -> NSBitmapImageRep {
            let r = view.bitmapImageRepForCachingDisplay(in: view.bounds)!
            view.cacheDisplay(in: view.bounds, to: r)
            return r
        }
        var shots: [NSBitmapImageRep] = []
        if intent == .detect {
            view.mouseMoved(with: event(.mouseMoved, from))
            // The detector builds off the main thread; then auto-padding analyses the element.
            for _ in 0..<40 where view.detectCandidateCount == 0 { try? await Task.sleep(for: .milliseconds(100)) }
            try? await Task.sleep(for: .milliseconds(400))
            shots.append(snap())
            for st in steps {
                view.stepDetect(st)
                shots.append(snap())
            }
            if padSteps != 0 {
                view.adjustPadding(by: CGFloat(padSteps))
                shots.append(snap())
            }
            return shots
        }
        view.mouseDown(with: event(.leftMouseDown, from))
        view.mouseDragged(with: event(.leftMouseDragged, to))
        try? await Task.sleep(for: .milliseconds(400))   // pad analysis runs off the main thread
        shots.append(snap())
        if padSteps != 0 {
            view.adjustPadding(by: CGFloat(padSteps))
            shots.append(snap())
        }
        return shots
    }
}
#endif
