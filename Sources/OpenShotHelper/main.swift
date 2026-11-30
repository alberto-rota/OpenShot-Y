import AppKit
import Carbon.HIToolbox

// OpenShot-Y Helper: a tiny login item used when "Stay in menu bar" is off.
// It only listens for the global shortcuts and opens OpenShot-Y to run the action; the main app
// takes the capture and quits. Lives in OpenShot-Y.app/Contents/Library/LoginItems.
//
// Talks to the main app through the main app's preferences and distributed notifications:
//   helperHotKeys            [[action, keyCode, carbonMods]] written by the main app
//   <mainID>.hotkeys         object "reload" | "suspend" (while a new shortcut is being typed)
//   <mainID>.perform         object = action, posted when the main app is already running

let mainID = "app.openshot.OpenShot"

@MainActor
final class Helper: NSObject, NSApplicationDelegate {
    private var refs: [EventHotKeyRef] = []
    private var actions: [UInt32: String] = [:]
    private let prefs = UserDefaults(suiteName: mainID)!

    func applicationDidFinishLaunching(_ notification: Notification) {
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, event, _ -> OSStatus in
            var hk = EventHotKeyID()
            let err = GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                                        nil, MemoryLayout<EventHotKeyID>.size, nil, &hk)
            guard err == noErr else { return err }
            let id = hk.id
            Task { @MainActor in (NSApp.delegate as? Helper)?.fire(id) }
            return noErr
        }, 1, &spec, nil, nil)

        DistributedNotificationCenter.default().addObserver(forName: .init(mainID + ".hotkeys"), object: nil, queue: .main) { note in
            let suspend = (note.object as? String) == "suspend"
            MainActor.assumeIsolated { self.reload(suspended: suspend) }
        }
        reload(suspended: false)
    }

    private func reload(suspended: Bool) {
        prefs.synchronize()
        // Only needed while the main app is not staying in the menu bar.
        if prefs.object(forKey: "stayInMenuBar") as? Bool ?? true {
            NSApp.terminate(nil)
            return
        }
        for ref in refs { UnregisterEventHotKey(ref) }
        refs.removeAll()
        actions.removeAll()
        guard !suspended, let list = prefs.array(forKey: "helperHotKeys") as? [[Any]] else { return }
        var nextID: UInt32 = 1
        for entry in list {
            guard entry.count == 3, let action = entry[0] as? String,
                  let key = (entry[1] as? NSNumber)?.uint32Value, let mods = (entry[2] as? NSNumber)?.uint32Value else { continue }
            var ref: EventHotKeyRef?
            let hkID = EventHotKeyID(signature: OSType(0x4F53_4850), id: nextID) // 'OSHP'
            if RegisterEventHotKey(key, mods, hkID, GetApplicationEventTarget(), 0, &ref) == noErr, let ref {
                refs.append(ref)
                actions[nextID] = action
            } else {
                NSLog("OpenShot Helper: could not register shortcut for \(action)")
            }
            nextID += 1
        }
    }

    fileprivate func fire(_ id: UInt32) {
        guard let action = actions[id] else { return }
        if !NSRunningApplication.runningApplications(withBundleIdentifier: mainID).isEmpty {
            DistributedNotificationCenter.default().postNotificationName(.init(mainID + ".perform"), object: action,
                                                                         userInfo: nil, deliverImmediately: true)
            return
        }
        let config = NSWorkspace.OpenConfiguration()
        config.arguments = ["--perform", action]
        config.activates = false
        NSWorkspace.shared.openApplication(at: mainAppURL, configuration: config) { _, error in
            if let error { NSLog("OpenShot Helper: could not open OpenShot-Y: \(error)") }
        }
    }

    /// The app this helper is bundled in (…/OpenShot-Y.app/Contents/Library/LoginItems/Helper.app).
    private var mainAppURL: URL {
        let outer = Bundle.main.bundleURL.deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        if Bundle(url: outer)?.bundleIdentifier == mainID { return outer }
        return NSWorkspace.shared.urlForApplication(withBundleIdentifier: mainID) ?? outer
    }
}

MainActor.assumeIsolated {
    let app = NSApplication.shared
    let delegate = Helper()
    app.delegate = delegate
    app.setActivationPolicy(.accessory)
    withExtendedLifetime(delegate) { app.run() }
}
