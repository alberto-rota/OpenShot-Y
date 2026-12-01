import AppKit
import Carbon.HIToolbox

/// Global hotkeys via Carbon's RegisterEventHotKey (no Accessibility permission required).
@MainActor
final class HotKeyManager {
    static let shared = HotKeyManager()

    private var handlers: [UInt32: @MainActor () -> Void] = [:]
    private var refs: [EventHotKeyRef] = []
    private var nextID: UInt32 = 1
    private var installed = false

    func register(keyCode: UInt32, modifiers: UInt32, handler: @escaping @MainActor () -> Void) {
        installHandlerIfNeeded()
        let hkID = EventHotKeyID(signature: OSType(0x4647_4B59), id: nextID) // 'FGKY'
        var ref: EventHotKeyRef?
        let status = RegisterEventHotKey(keyCode, modifiers, hkID, GetApplicationEventTarget(), 0, &ref)
        if status == noErr, let ref {
            handlers[nextID] = handler
            refs.append(ref)
        } else {
            NSLog("OpenShot: failed to register hotkey \(keyCode) (status \(status)); it may be taken by another app.")
        }
        nextID += 1
    }

    func unregisterAll() {
        for ref in refs { UnregisterEventHotKey(ref) }
        refs.removeAll()
        handlers.removeAll()
    }

    func fire(_ id: UInt32) {
        if id == Self.escapeID { escapeHandler?(); return }
        handlers[id]?()
    }

    // MARK: Esc while a capture is in progress

    // The capture overlay reads keys through the app's own event stream, which only works while
    // OpenShot is the active app. macOS can refuse NSApp.activate() (a shortcut pressed in another
    // app, or the non-activating status panel), and Esc then went to the app underneath.
    // Holding Esc as a hotkey for the length of a capture makes it work whatever has focus.
    private static let escapeID: UInt32 = 0xE5C
    private var escapeRef: EventHotKeyRef?
    private var escapeHandler: (@MainActor () -> Void)?
    private var escapeToken = 0

    /// Esc runs `handler` until `releaseEscape(token)`. A newer claim replaces an older one.
    @discardableResult
    func claimEscape(_ handler: @escaping @MainActor () -> Void) -> Int {
        installHandlerIfNeeded()
        escapeToken += 1
        escapeHandler = handler
        if escapeRef == nil {
            var ref: EventHotKeyRef?
            let hkID = EventHotKeyID(signature: OSType(0x4647_4B59), id: Self.escapeID)
            if RegisterEventHotKey(UInt32(kVK_Escape), 0, hkID, GetApplicationEventTarget(), 0, &ref) == noErr {
                escapeRef = ref
            } else {
                NSLog("OpenShot: couldn't hold Esc for the capture; it works only while OpenShot is active.")
            }
        }
        return escapeToken
    }

    /// Gives Esc back to other apps, unless someone claimed it again since `token`.
    func releaseEscape(_ token: Int) {
        guard token == escapeToken else { return }
        escapeHandler = nil
        if let escapeRef { UnregisterEventHotKey(escapeRef) }
        escapeRef = nil
    }

    private func installHandlerIfNeeded() {
        guard !installed else { return }
        installed = true
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, event, _ -> OSStatus in
            var hk = EventHotKeyID()
            let err = GetEventParameter(event,
                                        EventParamName(kEventParamDirectObject),
                                        EventParamType(typeEventHotKeyID),
                                        nil,
                                        MemoryLayout<EventHotKeyID>.size,
                                        nil,
                                        &hk)
            guard err == noErr else { return err }
            let id = hk.id
            Task { @MainActor in HotKeyManager.shared.fire(id) }
            return noErr
        }, 1, &spec, nil, nil)
    }
}
