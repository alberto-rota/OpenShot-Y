import AppKit
import ServiceManagement

/// On-the-fly mode: opening the app starts a capture, and the app quits once that capture is
/// saved and nothing of it is left on screen (editor, settings, toasts).
/// Hold ⌥ while opening the app to get Settings instead of a capture.
///
/// The global shortcuts are then handled by OpenShot-Y Helper, a small login item that opens the
/// app with `--perform <action>` (or sends `.perform` if it is already running).
@MainActor
enum OnTheFly {
    static var isActive: Bool { Prefs.onTheFly }

    static let mainID = "app.openshot.OpenShot"
    private static let helper = SMAppService.loginItem(identifier: "app.openshot.OpenShot.Helper")
    private static var timer: Timer?
    /// When the app last had something on screen; it quits a few seconds after, so the menu bar icon
    /// can still be clicked (Settings, another capture).
    private static var lastBusy = Date()
    private static let grace: TimeInterval = 4

    /// True while the helper owns the global shortcuts, so this app must not register them too.
    static var helperOwnsHotKeys: Bool { isActive && helper.status == .enabled }

    /// Called once at launch.
    static func startIfNeeded() {
        DistributedNotificationCenter.default().addObserver(forName: .init(mainID + ".perform"), object: nil, queue: .main) { note in
            guard let raw = note.object as? String, let a = ShortcutAction(rawValue: raw) else { return }
            MainActor.assumeIsolated { perform(a) }
        }
        syncHelper()

        let args = CommandLine.arguments
        let requested = args.firstIndex(of: "--perform").flatMap { i in
            i + 1 < args.count ? ShortcutAction(rawValue: args[i + 1]) : nil
        }
        guard isActive || requested != nil else { return }
        if let requested {
            requested.perform()          // opened by the helper's shortcut (⌥ may still be held)
        } else if NSEvent.modifierFlags.contains(.option) {
            SettingsWindowController.show()
        } else {
            CaptureCoordinator.shared.allInOne()
        }
        if isActive { watch() }
    }

    /// The app was opened again while still running (e.g. the editor is open).
    static func reopen() {
        guard isActive else { return }
        if NSEvent.modifierFlags.contains(.option) {
            SettingsWindowController.show()
            watch()
        } else {
            perform(.allInOne)
        }
    }

    private static func perform(_ a: ShortcutAction) {
        a.perform()
        if isActive { watch() }
    }

    /// On-the-fly mode was toggled in Settings.
    static func didChangeSetting() {
        if isActive, SMAppService.mainApp.status == .enabled {
            try? SMAppService.mainApp.unregister()   // a capture at every login is not what anyone wants
        }
        syncHelper()
        NotificationCenter.default.post(name: hotKeysChanged, object: nil)
        if isActive { watch() } else { timer?.invalidate(); timer = nil }
    }

    /// Lets the app delegate re-register (or drop) its own hotkeys when the helper takes over or leaves.
    static let hotKeysChanged = Notification.Name("OnTheFly.hotKeysChanged")

    /// Publishes the current shortcuts for the helper and tells it to reload.
    static func publishHotKeys(_ list: [(ShortcutAction, KeyCombo)], suspended: Bool) {
        let entries: [[Any]] = list.map { [$0.0.rawValue, NSNumber(value: $0.1.keyCode), NSNumber(value: $0.1.carbonMods)] }
        UserDefaults.standard.set(entries, forKey: "helperHotKeys")
        UserDefaults.standard.synchronize()
        DistributedNotificationCenter.default().postNotificationName(.init(mainID + ".hotkeys"), object: suspended ? "suspend" : "reload",
                                                                     userInfo: nil, deliverImmediately: true)
    }

    /// Helper runs exactly while on-the-fly mode is on.
    private static func syncHelper() {
        // Written explicitly so the helper (which cannot see registered defaults) reads the right value.
        UserDefaults.standard.set(!Prefs.onTheFly, forKey: "stayInMenuBar")
        do {
            if isActive, helper.status != .enabled {
                try helper.register()
            } else if !isActive, helper.status == .enabled || helper.status == .requiresApproval {
                try helper.unregister()
            }
        } catch {
            NSLog("OpenShot: helper login item \(isActive ? "register" : "unregister") failed: \(error)")
        }
    }

    /// Polls in the default run-loop mode, so it pauses while the status menu is open.
    private static func watch() {
        lastBusy = Date()
        guard timer == nil else { return }
        let t = Timer(timeInterval: 0.4, repeats: true) { _ in
            MainActor.assumeIsolated { quitIfIdle() }
        }
        RunLoop.main.add(t, forMode: .default)
        timer = t
    }

    private static func quitIfIdle() {
        guard isActive else { return }
        let userWindowOpen = NSApp.windows.contains { w in
            w.isVisible && (w.styleMask.contains(.titled) || w is PinWindow)
        }
        let busy = !CaptureCoordinator.shared.isIdle || Toast.isShowing || NSApp.modalWindow != nil
            || QuickAccess.shared.isShowing || userWindowOpen || StatusPanelController.shared.isShown
        if busy { lastBusy = Date(); return }
        guard Date().timeIntervalSince(lastBusy) >= grace else { return }
        timer?.invalidate()
        timer = nil
        NSApp.terminate(nil)
    }
}
