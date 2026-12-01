import AppKit
import Carbon.HIToolbox
import UniformTypeIdentifiers

@main
enum OpenShotMain {
    @MainActor
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        withExtendedLifetime(delegate) {
            app.run()
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var statusItem: NSStatusItem!
    private let menu = NSMenu()
    private var hideIconsItem: NSMenuItem?
    private var autoPadItem: NSMenuItem?
    private var restoreItem: NSMenuItem?
    private var afterCaptureItems: [NSMenuItem] = []
    private var shortcutItems: [(ShortcutAction, NSMenuItem)] = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        LegacyMigration.run()
        Prefs.registerDefaults()
        #if SELFTEST
        if SelfTest.runIfRequested() { return }
        #endif
        buildMainMenu()
        buildStatusItem()

        ShortcutStore.shared.onChange = { [weak self] suspended in
            self?.registerHotKeys(suspended: suspended)
        }
        NotificationCenter.default.addObserver(forName: OnTheFly.hotKeysChanged, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.registerHotKeys(suspended: false) }
        }
        OnTheFly.startIfNeeded()          // registers the helper first, so the hotkeys below go to the right process
        registerHotKeys(suspended: false)
        Cleanup.start()

        CaptureCoordinator.shared.onRecordingStateChange = { [weak self] recording in
            self?.updateStatusIcon(recording: recording)
        }

        // Trigger the Screen Recording permission prompt early.
        if !CGPreflightScreenCaptureAccess() {
            CGRequestScreenCaptureAccess()
        }
    }

    /// Opening the app again while it runs (Dock, Finder, Spotlight).
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        OnTheFly.reopen()
        return true
    }

    /// (Re)registers every global hotkey from the shortcut store. Suspended while a new shortcut is being typed.
    private func registerHotKeys(suspended: Bool) {
        HotKeyManager.shared.unregisterAll()
        let list = ShortcutAction.allCases.compactMap { a in ShortcutStore.shared.combo(a).map { (a, $0) } }
        OnTheFly.publishHotKeys(list, suspended: suspended)
        // In on-the-fly mode the helper owns the shortcuts (two registrations would clash).
        if !suspended, !OnTheFly.helperOwnsHotKeys {
            for (a, c) in list {
                HotKeyManager.shared.register(keyCode: c.keyCode, modifiers: c.carbonMods) { a.perform() }
            }
        }
        refreshMenuShortcuts()
    }

    private func refreshMenuShortcuts() {
        for (a, item) in shortcutItems {
            let c = ShortcutStore.shared.combo(a)
            item.keyEquivalent = c?.menuKey ?? ""
            item.keyEquivalentModifierMask = c?.menuModifiers ?? []
        }
    }

    // MARK: Status item

    private func buildStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)

        func add(_ a: ShortcutAction, to target: NSMenu? = nil) {
            let m = target ?? menu
            let item = NSMenuItem(title: a.title, action: #selector(runShortcut(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = a.rawValue
            m.addItem(item)
            shortcutItems.append((a, item))
        }
        add(.allInOne)
        menu.addItem(.separator())
        [.area, .window, .fullscreen, .previous, .scrolling, .ocr].forEach { add($0) }

        let timerItem = NSMenuItem(title: "Self-Timer", action: nil, keyEquivalent: "")
        let timerMenu = NSMenu()
        add(.timer, to: timerMenu)
        timerMenu.addItem(.separator())
        for secs in [3, 5, 10] {
            let i = item("Capture Area in \(secs) s", #selector(timedCapture(_:)))
            i.tag = secs
            timerMenu.addItem(i)
        }
        timerItem.submenu = timerMenu
        menu.addItem(timerItem)

        menu.addItem(.separator())
        add(.record)
        add(.recordGIF)
        menu.addItem(.separator())
        let restore = NSMenuItem(title: "Restore Recently Closed", action: #selector(runShortcut(_:)), keyEquivalent: "")
        restore.target = self
        restore.representedObject = ShortcutAction.restoreQuickAccess.rawValue
        shortcutItems.append((.restoreQuickAccess, restore))
        restoreItem = restore
        menu.addItem(restore)
        menu.addItem(item("Close All Previews", #selector(closeAllPreviews)))
        menu.addItem(.separator())
        menu.addItem(item("Open Image to Annotate…", #selector(openImage)))
        menu.addItem(item("Open Video to Trim…", #selector(openVideo)))
        menu.addItem(item("Capture History…", #selector(openHistory)))
        menu.addItem(item("Tidy Desktop Screenshots…", #selector(tidyDesktop)))
        menu.addItem(item("Clean Up Old Captures…", #selector(cleanUp)))
        let afterItem = NSMenuItem(title: "After Capture", action: nil, keyEquivalent: "")
        let afterMenu = NSMenu()
        afterMenu.autoenablesItems = false
        for action in AfterCaptureAction.allCases {
            let i = item(action.label, #selector(setAfterCaptureAction(_:)))
            i.representedObject = action.rawValue
            afterMenu.addItem(i)
            afterCaptureItems.append(i)
        }
        afterItem.submenu = afterMenu
        menu.addItem(afterItem)
        let pad = item("Auto-Padding", #selector(toggleAutoPad))
        autoPadItem = pad
        menu.addItem(pad)
        shortcutItems.append((.toggleAutoPad, pad))
        let hide = item("Hide Desktop Icons", #selector(toggleDesktopIcons))
        hideIconsItem = hide
        menu.addItem(hide)
        menu.addItem(.separator())
        menu.addItem(item("About OpenShot-Y", #selector(about)))
        menu.addItem(item("Settings…", #selector(openSettings), key: ","))
        menu.addItem(item("Quit OpenShot-Y", #selector(quit), key: "q"))
        menu.delegate = self
        menu.autoenablesItems = false

        // Left click: the panel. Right click (or ⌃-click): this classic menu, with everything in it.
        statusItem.button?.sendAction(on: [.leftMouseDown, .rightMouseDown])
        StatusPanelController.shared.perform = { [weak self] cmd in self?.perform(cmd) }
        updateStatusIcon(recording: false)
    }

    @objc private func statusItemClicked(_ sender: NSStatusBarButton) {
        let e = NSApp.currentEvent
        if e?.type == .rightMouseDown || e?.modifierFlags.contains(.control) == true {
            StatusPanelController.shared.close()
            statusItem.menu = menu            // shown for this click only
            sender.performClick(nil)
            statusItem.menu = nil
        } else {
            StatusPanelController.shared.toggle(from: sender)
        }
    }

    private func perform(_ cmd: PanelCommand) {
        switch cmd {
        case .shortcut(let a): a.perform()
        case .timer(let secs): CaptureCoordinator.shared.captureWithTimer(secs)
        case .openHistoryItem(let url): if let i = CaptureItem.load(url: url) { EditorWindowController.open(i) }
        case .copyHistoryItem(let url): if let i = CaptureItem.load(url: url) { Clipboard.copy(i); Toast.show("Copied to clipboard") }
        case .pinHistoryItem(let url): if let i = CaptureItem.load(url: url) { PinWindow.pin(i) }
        case .revealHistoryItem(let url): NSWorkspace.shared.activateFileViewerSelecting([url])
        case .history: openHistory()
        case .openImage: openImage()
        case .openVideo: openVideo()
        case .tidyDesktop: tidyDesktop()
        case .cleanUp: cleanUp()
        case .closeAllPreviews: closeAllPreviews()
        case .settings: openSettings()
        case .about: about()
        case .quit: quit()
        }
    }

    private func item(_ title: String, _ sel: Selector, key: String = "") -> NSMenuItem {
        let i = NSMenuItem(title: title, action: sel, keyEquivalent: key)
        i.target = self
        return i
    }

    private func updateStatusIcon(recording: Bool) {
        guard let button = statusItem?.button else { return }
        if recording {
            let img = NSImage(systemSymbolName: "stop.circle.fill", accessibilityDescription: "Stop recording")
            button.image = img
            button.contentTintColor = .systemRed
            statusItem.menu = nil
            StatusPanelController.shared.close()
            button.target = self
            button.action = #selector(stopRecording)
        } else {
            button.image = ApertureGlyph.image()
            button.contentTintColor = nil
            statusItem.menu = nil
            button.target = self
            button.action = #selector(statusItemClicked(_:))
        }
    }

    func menuWillOpen(_ menu: NSMenu) {
        hideIconsItem?.state = DesktopIconsHider.shared.isHidden ? .on : .off
        autoPadItem?.state = Prefs.autoBalancePadding ? .on : .off
        restoreItem?.isEnabled = QuickAccess.shared.canRestore
        let current = Prefs.afterCaptureAction.rawValue
        for i in afterCaptureItems { i.state = (i.representedObject as? String) == current ? .on : .off }
        refreshMenuShortcuts()
    }

    // MARK: Actions

    @objc private func setAfterCaptureAction(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String, let a = AfterCaptureAction(rawValue: raw) else { return }
        Prefs.afterCaptureAction = a
    }

    @objc private func runShortcut(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String, let a = ShortcutAction(rawValue: raw) else { return }
        // Let the menu close before capturing so it does not appear in the frozen frame.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            MainActor.assumeIsolated { a.perform() }
        }
    }

    @objc private func timedCapture(_ sender: NSMenuItem) {
        let secs = sender.tag
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            MainActor.assumeIsolated { CaptureCoordinator.shared.captureWithTimer(secs) }
        }
    }

    @objc private func closeAllPreviews() { QuickAccess.shared.closeAll() }
    @objc private func tidyDesktop() { DesktopTidy.run() }
    @objc private func cleanUp() { Cleanup.runManually() }

    @objc private func openVideo() {
        NSApp.activate()
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.mpeg4Movie, .quickTimeMovie, .movie]
        panel.allowsMultipleSelection = false
        panel.directoryURL = Prefs.saveDirectory
        guard panel.runModal() == .OK, let url = panel.url else { return }
        VideoTrimmerController.open(url)
    }

    @objc private func stopRecording() {
        CaptureCoordinator.shared.toggleRecording(gif: false)
    }

    @objc private func openImage() {
        NSApp.activate()
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url,
              let src = CGImageSourceCreateWithURL(url as CFURL, nil),
              let img = CGImageSourceCreateImageAtIndex(src, 0, nil) else { return }
        let item = CaptureItem(image: img, scale: NSScreen.main?.backingScaleFactor ?? 2)
        item.fileURL = url
        EditorWindowController.open(item)
    }

    @objc private func openHistory() { HistoryWindowController.show() }
    @objc private func toggleAutoPad() { AutoPadToggle.toggle() }
    @objc private func toggleDesktopIcons() { DesktopIconsHider.shared.toggle() }
    @objc private func openSettings() { SettingsWindowController.show() }
    @objc private func about() {
        NSApp.activate()
        let credits = NSAttributedString(string: "Screenshots, recordings and annotations for macOS.\nEverything stays on your Mac.",
                                         attributes: [.font: NSFont.systemFont(ofSize: 11), .foregroundColor: NSColor.secondaryLabelColor])
        NSApp.orderFrontStandardAboutPanel(options: [.credits: credits])
    }
    @objc private func quit() { NSApp.terminate(nil) }

    // MARK: Main menu (enables Cmd+C/V/Z/W in text fields and windows)

    private func buildMainMenu() {
        let main = NSMenu()
        let appItem = NSMenuItem()
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "Quit OpenShot-Y", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = appMenu
        main.addItem(appItem)

        let fileItem = NSMenuItem()
        let fileMenu = NSMenu(title: "File")
        fileMenu.addItem(withTitle: "Close", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        fileItem.submenu = fileMenu
        main.addItem(fileItem)

        let editItem = NSMenuItem()
        let edit = NSMenu(title: "Edit")
        edit.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editItem.submenu = edit
        main.addItem(editItem)
        NSApp.mainMenu = main
    }
}
