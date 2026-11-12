import AppKit
import Carbon.HIToolbox

/// A key plus Carbon modifier mask, as registered with RegisterEventHotKey.
struct KeyCombo: Equatable, Codable {
    var keyCode: UInt32
    var carbonMods: UInt32
    var key: String   // display name of the key, e.g. "1", "A", "F5", "Space"

    var display: String {
        var s = ""
        if carbonMods & UInt32(controlKey) != 0 { s += "⌃" }
        if carbonMods & UInt32(optionKey) != 0 { s += "⌥" }
        if carbonMods & UInt32(shiftKey) != 0 { s += "⇧" }
        if carbonMods & UInt32(cmdKey) != 0 { s += "⌘" }
        return s + key
    }

    var menuModifiers: NSEvent.ModifierFlags {
        var f: NSEvent.ModifierFlags = []
        if carbonMods & UInt32(controlKey) != 0 { f.insert(.control) }
        if carbonMods & UInt32(optionKey) != 0 { f.insert(.option) }
        if carbonMods & UInt32(shiftKey) != 0 { f.insert(.shift) }
        if carbonMods & UInt32(cmdKey) != 0 { f.insert(.command) }
        return f
    }

    /// Single-character keys can be shown as menu key equivalents; named keys cannot.
    var menuKey: String { key.count == 1 ? key.lowercased() : "" }

    static func carbon(from flags: NSEvent.ModifierFlags) -> UInt32 {
        var m: UInt32 = 0
        if flags.contains(.control) { m |= UInt32(controlKey) }
        if flags.contains(.option) { m |= UInt32(optionKey) }
        if flags.contains(.shift) { m |= UInt32(shiftKey) }
        if flags.contains(.command) { m |= UInt32(cmdKey) }
        return m
    }

    static func optShift(_ keyCode: Int, _ key: String) -> KeyCombo {
        KeyCombo(keyCode: UInt32(keyCode), carbonMods: UInt32(optionKey | shiftKey), key: key)
    }

    private static let named: [Int: String] = [
        kVK_Space: "Space", kVK_Return: "↩", kVK_Tab: "⇥", kVK_Delete: "⌫", kVK_ForwardDelete: "⌦",
        kVK_Escape: "⎋", kVK_LeftArrow: "←", kVK_RightArrow: "→", kVK_UpArrow: "↑", kVK_DownArrow: "↓",
        kVK_Home: "↖", kVK_End: "↘", kVK_PageUp: "⇞", kVK_PageDown: "⇟",
        kVK_F1: "F1", kVK_F2: "F2", kVK_F3: "F3", kVK_F4: "F4", kVK_F5: "F5", kVK_F6: "F6",
        kVK_F7: "F7", kVK_F8: "F8", kVK_F9: "F9", kVK_F10: "F10", kVK_F11: "F11", kVK_F12: "F12",
        kVK_F13: "F13", kVK_F14: "F14", kVK_F15: "F15", kVK_F16: "F16", kVK_F17: "F17", kVK_F18: "F18",
        kVK_F19: "F19", kVK_F20: "F20",
    ]

    static func isFunctionKey(_ keyCode: UInt16) -> Bool { (named[Int(keyCode)] ?? "").hasPrefix("F") }

    /// Name of a key on the current keyboard layout, ignoring modifiers.
    static func keyName(_ keyCode: UInt16) -> String {
        if let s = named[Int(keyCode)] { return s }
        guard let src = TISCopyCurrentKeyboardLayoutInputSource()?.takeRetainedValue(),
              let ptr = TISGetInputSourceProperty(src, kTISPropertyUnicodeKeyLayoutData) else { return "?" }
        let data = Unmanaged<CFData>.fromOpaque(ptr).takeUnretainedValue() as Data
        var dead: UInt32 = 0
        var chars = [UniChar](repeating: 0, count: 4)
        var len = 0
        let status = data.withUnsafeBytes { buf -> OSStatus in
            guard let base = buf.baseAddress else { return -1 }
            return UCKeyTranslate(base.assumingMemoryBound(to: UCKeyboardLayout.self), keyCode,
                                  UInt16(kUCKeyActionDisplay), 0, UInt32(LMGetKbdType()),
                                  OptionBits(kUCKeyTranslateNoDeadKeysBit), &dead, 4, &len, &chars)
        }
        guard status == noErr, len > 0 else { return "?" }
        return String(utf16CodeUnits: chars, count: len).uppercased()
    }
}

/// Every action that can have a global shortcut.
enum ShortcutAction: String, CaseIterable, Identifiable {
    case allInOne, area, detect, window, fullscreen, previous, scrolling, timer, ocr, record, recordGIF, toggleAutoPad, restoreQuickAccess

    var id: String { rawValue }

    var title: String {
        switch self {
        case .allInOne: return "All-in-One…"
        case .area: return "Capture Area"
        case .detect: return "Detect & Capture"
        case .window: return "Capture Window"
        case .fullscreen: return "Capture Fullscreen"
        case .previous: return "Capture Previous Area"
        case .scrolling: return "Scrolling Capture"
        case .timer: return "Self-Timer Capture"
        case .ocr: return "Capture Text (OCR)"
        case .record: return "Record Screen"
        case .recordGIF: return "Record GIF"
        case .toggleAutoPad: return "Toggle Auto-Padding"
        case .restoreQuickAccess: return "Restore Recently Closed"
        }
    }

    var defaultCombo: KeyCombo? {
        switch self {
        case .allInOne: return .optShift(kVK_ANSI_0, "0")
        case .area: return .optShift(kVK_ANSI_1, "1")
        case .window: return .optShift(kVK_ANSI_2, "2")
        case .fullscreen: return .optShift(kVK_ANSI_3, "3")
        case .scrolling: return .optShift(kVK_ANSI_4, "4")
        case .record: return .optShift(kVK_ANSI_5, "5")
        case .ocr: return .optShift(kVK_ANSI_6, "6")
        case .previous: return .optShift(kVK_ANSI_7, "7")
        case .timer: return .optShift(kVK_ANSI_8, "8")
        case .detect: return .optShift(kVK_ANSI_9, "9")
        case .recordGIF: return nil
        case .toggleAutoPad: return nil
        case .restoreQuickAccess: return nil
        }
    }

    @MainActor
    func perform() {
        let c = CaptureCoordinator.shared
        switch self {
        case .allInOne: c.allInOne()
        case .area: c.captureArea()
        case .detect: c.captureDetect()
        case .window: c.captureWindow()
        case .fullscreen: c.captureFullscreen()
        case .previous: c.capturePreviousArea()
        case .scrolling: c.scrollingCapture()
        case .timer: c.captureWithTimer(Prefs.selfTimerSeconds)
        case .ocr: c.captureText()
        case .record: c.toggleRecording(gif: false)
        case .recordGIF: c.toggleRecording(gif: true)
        case .toggleAutoPad: AutoPadToggle.toggle()
        case .restoreQuickAccess: QuickAccess.shared.restoreLast()
        }
    }
}

extension ShortcutAction {
    /// The capture modes offered by the All-in-One bar, in order (keys 1–8).
    static let captureModes: [ShortcutAction] = [.area, .detect, .window, .fullscreen, .scrolling, .timer, .ocr, .record, .recordGIF]

    var isCaptureMode: Bool { Self.captureModes.contains(self) }
    /// Modes that hover windows by default.
    var prefersWindowMode: Bool { self == .window || self == .record || self == .recordGIF }
    /// Modes that act on the live screen (no frozen frame).
    var isLive: Bool { self == .scrolling || self == .timer || self == .record || self == .recordGIF }
    var allowsWindowPick: Bool { self != .scrolling && self != .ocr && self != .detect }
    var allowsFullDisplay: Bool { self != .scrolling }
    var supportsAutoPad: Bool { self == .area || self == .detect }
}

/// The mode All-in-One starts in.
enum DefaultCaptureMode {
    static let lastUsed = "lastUsed"

    static var current: ShortcutAction {
        let d = UserDefaults.standard
        let raw = d.string(forKey: "defaultCaptureMode") ?? ShortcutAction.area.rawValue
        if raw == lastUsed {
            return ShortcutAction(rawValue: d.string(forKey: "lastCaptureMode") ?? "").flatMap { $0.isCaptureMode ? $0 : nil } ?? .area
        }
        return ShortcutAction(rawValue: raw).flatMap { $0.isCaptureMode ? $0 : nil } ?? .area
    }

    static func remember(_ mode: ShortcutAction) {
        UserDefaults.standard.set(mode.rawValue, forKey: "lastCaptureMode")
    }
}

@MainActor
enum AutoPadToggle {
    static func toggle() {
        let on = !Prefs.autoBalancePadding
        UserDefaults.standard.set(on, forKey: "autoBalancePadding")
        Toast.show(on ? "Auto-padding on" : "Auto-padding off", symbol: "rectangle.center.inset.filled", duration: 1.2)
    }
}

/// Single keys that work while the capture overlay is open.
enum OverlayKey: String, CaseIterable, Identifiable {
    case switchMode, fullDisplay, autoPad

    var id: String { rawValue }

    var title: String {
        switch self {
        case .switchMode: return "Switch area / window"
        case .fullDisplay: return "Capture whole display"
        case .autoPad: return "Auto-padding on / off"
        }
    }

    var defaultCombo: KeyCombo {
        switch self {
        case .switchMode: return KeyCombo(keyCode: UInt32(kVK_Space), carbonMods: 0, key: "Space")
        case .fullDisplay: return KeyCombo(keyCode: UInt32(kVK_ANSI_F), carbonMods: 0, key: "F")
        case .autoPad: return KeyCombo(keyCode: UInt32(kVK_ANSI_B), carbonMods: 0, key: "B")
        }
    }

    /// Keys the overlay already uses for something else.
    static func isReserved(_ keyCode: UInt16) -> Bool {
        let reserved = [kVK_Escape, kVK_LeftArrow, kVK_RightArrow, kVK_UpArrow, kVK_DownArrow, kVK_Tab, kVK_ANSI_1, kVK_ANSI_2,
                        kVK_ANSI_3, kVK_ANSI_4, kVK_ANSI_5, kVK_ANSI_6, kVK_ANSI_7, kVK_ANSI_8, kVK_ANSI_9]
        return reserved.contains(Int(keyCode))
    }
}

extension KeyCombo {
    func matches(_ e: NSEvent) -> Bool {
        UInt32(e.keyCode) == keyCode
            && KeyCombo.carbon(from: e.modifierFlags.intersection([.command, .option, .control, .shift])) == carbonMods
    }
}

/// User-assigned shortcuts, persisted in UserDefaults. A nil combo means "no shortcut".
@MainActor
final class ShortcutStore: ObservableObject {
    static let shared = ShortcutStore()
    private let key = "shortcuts.v1"
    private let overlayDefaultsKey = "overlayKeys.v1"

    @Published private(set) var combos: [ShortcutAction: KeyCombo?] = [:]
    @Published private(set) var recording: ShortcutAction?
    @Published private(set) var overlayCombos: [OverlayKey: KeyCombo] = [:]
    @Published private(set) var recordingOverlay: OverlayKey?

    /// Called whenever hotkeys must be (re)registered; `suspended` is true while recording a new shortcut.
    var onChange: ((_ suspended: Bool) -> Void)?

    private var monitor: Any?

    private init() {
        if let data = UserDefaults.standard.data(forKey: key),
           let stored = try? JSONDecoder().decode([String: KeyCombo?].self, from: data) {
            for (k, v) in stored { if let a = ShortcutAction(rawValue: k) { combos[a] = v } }
        }
        if let data = UserDefaults.standard.data(forKey: overlayDefaultsKey),
           let stored = try? JSONDecoder().decode([String: KeyCombo].self, from: data) {
            for (k, v) in stored { if let o = OverlayKey(rawValue: k) { overlayCombos[o] = v } }
        }
    }

    func overlayKey(_ o: OverlayKey) -> KeyCombo { overlayCombos[o] ?? o.defaultCombo }

    func setOverlay(_ o: OverlayKey, _ combo: KeyCombo) {
        // Swap with another overlay key that already uses this combo.
        if let other = OverlayKey.allCases.first(where: { $0 != o && overlayKey($0) == combo }) {
            overlayCombos[other] = overlayKey(o)
        }
        overlayCombos[o] = combo
        persistOverlay()
    }

    func beginRecordingOverlay(_ o: OverlayKey) {
        endRecording()
        recordingOverlay = o
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] e in
            guard let self, let target = self.recordingOverlay else { return e }
            let mods = e.modifierFlags.intersection([.command, .option, .control, .shift])
            if e.keyCode == UInt16(kVK_Escape) && mods.isEmpty {
                self.endRecording()
                return nil
            }
            guard !OverlayKey.isReserved(e.keyCode), mods.subtracting(.shift).isEmpty else {
                NSSound.beep()
                return nil
            }
            let combo = KeyCombo(keyCode: UInt32(e.keyCode), carbonMods: KeyCombo.carbon(from: mods), key: KeyCombo.keyName(e.keyCode))
            self.endRecording(notify: false)
            self.setOverlay(target, combo)
            return nil
        }
    }

    private func persistOverlay() {
        var out: [String: KeyCombo] = [:]
        for (o, c) in overlayCombos { out[o.rawValue] = c }
        if let data = try? JSONEncoder().encode(out) { UserDefaults.standard.set(data, forKey: overlayDefaultsKey) }
    }

    func combo(_ a: ShortcutAction) -> KeyCombo? {
        if let stored = combos[a] { return stored }
        return a.defaultCombo
    }

    func set(_ a: ShortcutAction, _ combo: KeyCombo?) {
        // A combo can belong to one action only.
        if let combo {
            for other in ShortcutAction.allCases where other != a && self.combo(other) == combo { combos[other] = .some(nil) }
        }
        combos[a] = .some(combo)
        persist()
        onChange?(false)
    }

    func resetAll() {
        combos = [:]
        overlayCombos = [:]
        persist()
        persistOverlay()
        onChange?(false)
    }

    func beginRecording(_ a: ShortcutAction) {
        endRecording()
        recording = a
        onChange?(true)
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] e in
            guard let self, let action = self.recording else { return e }
            let mods = e.modifierFlags.intersection([.command, .option, .control, .shift])
            if e.keyCode == UInt16(kVK_Escape) && mods.isEmpty {
                self.endRecording()
                return nil
            }
            let hasRealModifier = !mods.intersection([.command, .option, .control]).isEmpty
            guard hasRealModifier || KeyCombo.isFunctionKey(e.keyCode) else {
                NSSound.beep()
                return nil
            }
            let combo = KeyCombo(keyCode: UInt32(e.keyCode), carbonMods: KeyCombo.carbon(from: mods),
                                 key: KeyCombo.keyName(e.keyCode))
            self.endRecording(notify: false)
            self.set(action, combo)
            return nil
        }
    }

    func endRecording(notify: Bool = true) {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        let was = recording
        recording = nil
        recordingOverlay = nil
        if was != nil && notify { onChange?(false) }
    }

    private func persist() {
        var out: [String: KeyCombo?] = [:]
        for (a, c) in combos { out[a.rawValue] = c }
        if let data = try? JSONEncoder().encode(out) { UserDefaults.standard.set(data, forKey: key) }
    }
}
