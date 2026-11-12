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
        handlers[id]?()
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
