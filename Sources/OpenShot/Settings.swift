import AppKit
import SwiftUI
import ServiceManagement

/// UserDefaults-backed preferences. Keys match the @AppStorage keys used in SettingsView.
enum Prefs {
    private static var d: UserDefaults { .standard }

    static func registerDefaults() {
        let desktop = FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask).first!.path
        d.register(defaults: [
            "saveDirectory": desktop,
            "imageFormat": "png",
            "afterShowOverlay": true,
            "afterCopy": false,
            "afterSave": true,
            "afterOpenEditor": false,
            "overlayTimeout": 8.0,
            "windowShadow": true,
            "freezeScreen": true,
            "showCursor": false,
            "playSound": true,
            "historyEnabled": true,
            "recordFPS": 60,
            "recordMic": false,
            "recordSystemAudio": false,
            "recordShowClicks": true,
            "recordShowCursor": true,
            "gifFPS": 15,
            "gifMaxWidth": 960.0,
            "quickAccessSide": "left",
            "quickAccessSize": 1.0,
            "selfTimerSeconds": 5,
            "recordShowKeystrokes": false,
            "recordWebcam": false,
            "autoBalancePadding": false,
            "nameTemplate": Naming.defaultTemplate,
            "folderOrganization": "none",
            "cleanupDays": 0,
            "autoRedact": false,
            "redactStyle": "box",
            "defaultCaptureMode": "area",
            "exportSize": "full",
            "exportMaxWidth": 0,
            "exportSizeOnCopy": true,
            "stayInMenuBar": true,   // stored inverted: false = on-the-fly mode
        ])
    }

    static var saveDirectory: URL { URL(fileURLWithPath: d.string(forKey: "saveDirectory") ?? NSHomeDirectory()) }
    static var imageFormat: String { d.string(forKey: "imageFormat") ?? "png" }
    static var afterShowOverlay: Bool { d.bool(forKey: "afterShowOverlay") }
    static var afterCopy: Bool { d.bool(forKey: "afterCopy") }
    static var afterSave: Bool { d.bool(forKey: "afterSave") }
    static var afterOpenEditor: Bool { d.bool(forKey: "afterOpenEditor") }
    /// The default action, stored as the existing "afterSave" / "afterCopy" / "afterOpenEditor" keys.
    static var afterCaptureAction: AfterCaptureAction {
        get { AfterCaptureAction(save: afterSave, copy: afterCopy, edit: afterOpenEditor) }
        set {
            let flags = newValue.flags(keepingEditor: afterOpenEditor, from: afterCaptureAction)
            d.set(flags.save, forKey: "afterSave"); d.set(flags.copy, forKey: "afterCopy"); d.set(flags.edit, forKey: "afterOpenEditor")
        }
    }
    static var overlayTimeout: Double { d.double(forKey: "overlayTimeout") }
    static var windowShadow: Bool { d.bool(forKey: "windowShadow") }
    static var freezeScreen: Bool { d.bool(forKey: "freezeScreen") }
    static var showCursor: Bool { d.bool(forKey: "showCursor") }
    static var playSound: Bool { d.bool(forKey: "playSound") }
    static var historyEnabled: Bool { d.bool(forKey: "historyEnabled") }
    static var recordFPS: Int { max(1, d.integer(forKey: "recordFPS")) }
    static var recordMic: Bool { d.bool(forKey: "recordMic") }
    static var recordSystemAudio: Bool { d.bool(forKey: "recordSystemAudio") }
    static var recordShowClicks: Bool { d.bool(forKey: "recordShowClicks") }
    static var recordShowCursor: Bool { d.bool(forKey: "recordShowCursor") }
    static var gifFPS: Int { max(1, d.integer(forKey: "gifFPS")) }
    static var gifMaxWidth: CGFloat { CGFloat(d.double(forKey: "gifMaxWidth")) }
    static var quickAccessOnRight: Bool { d.string(forKey: "quickAccessSide") == "right" }
    static var quickAccessSize: CGFloat { CGFloat(max(0.6, d.double(forKey: "quickAccessSize"))) }
    static var selfTimerSeconds: Int { max(1, d.integer(forKey: "selfTimerSeconds")) }
    static var recordShowKeystrokes: Bool { d.bool(forKey: "recordShowKeystrokes") }
    static var recordWebcam: Bool { d.bool(forKey: "recordWebcam") }
    static var autoBalancePadding: Bool { d.bool(forKey: "autoBalancePadding") }
    static var nameTemplate: String { d.string(forKey: "nameTemplate") ?? Naming.defaultTemplate }
    static var folderOrganization: String { d.string(forKey: "folderOrganization") ?? "none" }
    static var cleanupDays: Int { d.integer(forKey: "cleanupDays") }
    static var autoRedact: Bool { d.bool(forKey: "autoRedact") }
    /// On-the-fly mode: the app opens for a capture and quits after, instead of staying in the menu bar.
    /// Stored as "stayInMenuBar" (inverted) so settings from earlier versions carry over.
    static var onTheFly: Bool { !d.bool(forKey: "stayInMenuBar") }
    static var redactStyle: Redactor.Style { Redactor.Style(rawValue: d.string(forKey: "redactStyle") ?? "") ?? .box }
}

/// What every screenshot does right after it is taken.
enum AfterCaptureAction: String, CaseIterable, Identifiable {
    case save, copy, saveAndCopy, edit
    var id: String { rawValue }
    var saves: Bool { self == .save || self == .saveAndCopy }
    var copies: Bool { self == .copy || self == .saveAndCopy }
    var label: String {
        switch self {
        case .save: return "Save to folder"
        case .copy: return "Copy to clipboard"
        case .saveAndCopy: return "Save and copy"
        case .edit: return "Open in editor"
        }
    }
    /// "Open in editor" alone is its own action; with save or copy it is the extra
    /// "Also open the editor" option. No flag at all falls back to copying.
    init(save: Bool, copy: Bool, edit: Bool) {
        if !save && !copy && edit { self = .edit; return }
        self = save && copy ? .saveAndCopy : save ? .save : .copy
    }

    /// The three stored flags for this action. Choosing another action keeps the "also open the
    /// editor" option, except when leaving "Open in editor" itself.
    func flags(keepingEditor editor: Bool, from old: AfterCaptureAction) -> (save: Bool, copy: Bool, edit: Bool) {
        if self == .edit { return (false, false, true) }
        return (saves, copies, old == .edit ? false : editor)
    }
}

struct SettingsView: View {
    @AppStorage("saveDirectory") private var saveDirectory = ""
    @AppStorage("imageFormat") private var imageFormat = "png"
    @AppStorage("afterShowOverlay") private var afterShowOverlay = true
    @AppStorage("afterCopy") private var afterCopy = false
    @AppStorage("afterSave") private var afterSave = true
    @AppStorage("afterOpenEditor") private var afterOpenEditor = false
    @AppStorage("overlayTimeout") private var overlayTimeout = 8.0
    @AppStorage("windowShadow") private var windowShadow = true
    @AppStorage("freezeScreen") private var freezeScreen = true
    @AppStorage("showCursor") private var showCursor = false
    @AppStorage("playSound") private var playSound = true
    @AppStorage("historyEnabled") private var historyEnabled = true
    @AppStorage("recordFPS") private var recordFPS = 60
    @AppStorage("recordMic") private var recordMic = false
    @AppStorage("recordSystemAudio") private var recordSystemAudio = false
    @AppStorage("recordShowClicks") private var recordShowClicks = true
    @AppStorage("recordShowCursor") private var recordShowCursor = true
    @AppStorage("gifFPS") private var gifFPS = 15
    @AppStorage("gifMaxWidth") private var gifMaxWidth = 960.0
    @AppStorage("quickAccessSide") private var quickAccessSide = "left"
    @AppStorage("quickAccessSize") private var quickAccessSize = 1.0
    @AppStorage("selfTimerSeconds") private var selfTimerSeconds = 5
    @AppStorage("recordShowKeystrokes") private var recordShowKeystrokes = false
    @AppStorage("recordWebcam") private var recordWebcam = false
    @AppStorage("autoBalancePadding") private var autoBalancePadding = false
    @AppStorage("exportSize") private var exportSize = "full"
    @AppStorage("exportMaxWidth") private var exportMaxWidth = 0
    @AppStorage("exportSizeOnCopy") private var exportSizeOnCopy = true
    @AppStorage("stayInMenuBar") private var stayInMenuBar = true
    // Hand-written State storage (no @State macro: the Command Line Tools lack the SwiftUIMacros plugin)
    private let _launchAtLogin = State(initialValue: SMAppService.mainApp.status == .enabled)
    private var launchAtLogin: Bool { get { _launchAtLogin.wrappedValue } nonmutating set { _launchAtLogin.wrappedValue = newValue } }
    private var launchAtLoginBinding: Binding<Bool> { _launchAtLogin.projectedValue }
    private var afterCaptureAction: Binding<AfterCaptureAction> {
        Binding(
            get: { AfterCaptureAction(save: afterSave, copy: afterCopy, edit: afterOpenEditor) },
            set: {
                let old = AfterCaptureAction(save: afterSave, copy: afterCopy, edit: afterOpenEditor)
                let f = $0.flags(keepingEditor: afterOpenEditor, from: old)
                afterSave = f.save; afterCopy = f.copy; afterOpenEditor = f.edit
            }
        )
    }

    var body: some View {
        TabView {
            Form {
                Section("Saving") {
                    LabeledContent("Save to") {
                        HStack {
                            Text(saveDirectory).lineLimit(1).truncationMode(.middle).foregroundStyle(.secondary)
                            Button("Choose…", action: chooseFolder)
                        }
                    }
                    Picker("Format", selection: $imageFormat) {
                        Text("PNG").tag("png")
                        Text("JPEG").tag("jpg")
                    }
                    Picker("Resolution", selection: $exportSize) {
                        ForEach(ExportSize.allCases) { Text($0.label).tag($0.rawValue) }
                    }
                    Picker("Max width", selection: $exportMaxWidth) {
                        Text("No limit").tag(0)
                        ForEach([1024, 1280, 1600, 1920], id: \.self) { Text("\($0) px").tag($0) }
                    }
                    Toggle("Use the same size when copying and dragging", isOn: $exportSizeOnCopy)
                    LabeledContent("Example") {
                        Text(exportExample).font(.caption.monospaced()).foregroundStyle(.secondary)
                    }
                }
                Section("After capture") {
                    Toggle("Show Quick Access overlay", isOn: $afterShowOverlay)
                    Picker("Default action", selection: afterCaptureAction) {
                        ForEach(AfterCaptureAction.allCases) { Text($0.label).tag($0) }
                    }
                    .help("What every screenshot does as soon as it is taken. Images are saved to the folder chosen above; \"Open in editor\" only saves or copies when you do it from the editor.")
                    if afterCaptureAction.wrappedValue != .edit {
                        Toggle("Also open the annotation editor", isOn: $afterOpenEditor)
                    }
                    Picker("Overlay auto-close", selection: $overlayTimeout) {
                        Text("Never").tag(0.0)
                        Text("5 s").tag(5.0)
                        Text("8 s").tag(8.0)
                        Text("15 s").tag(15.0)
                        Text("30 s").tag(30.0)
                    }
                    Picker("Overlay position", selection: $quickAccessSide) {
                        Text("Bottom left").tag("left")
                        Text("Bottom right").tag("right")
                    }
                    Picker("Overlay size", selection: $quickAccessSize) {
                        Text("Small").tag(0.75)
                        Text("Medium").tag(1.0)
                        Text("Large").tag(1.3)
                    }
                }
                Section("Capture") {
                    Toggle("Freeze screen while selecting", isOn: $freezeScreen)
                    Toggle("Include window shadow", isOn: $windowShadow)
                    Toggle("Show cursor in fullscreen captures", isOn: $showCursor)
                    Toggle("Play sound", isOn: $playSound)
                    Toggle("Keep capture history", isOn: $historyEnabled)
                    Toggle("Auto-padding for area captures", isOn: $autoBalancePadding)
                        .help("On a solid background, the content gets equal margins. Previewed live while you drag; toggle with B while selecting.")
                    Picker("Self-timer", selection: $selfTimerSeconds) {
                        Text("3 s").tag(3)
                        Text("5 s").tag(5)
                        Text("10 s").tag(10)
                    }
                }
                Section {
                    Toggle("On-the-fly mode", isOn: Binding(get: { !stayInMenuBar }, set: { stayInMenuBar = !$0 }))
                        .onChange(of: stayInMenuBar) { _, stay in
                            if !stay { launchAtLogin = false }
                            OnTheFly.didChangeSetting()
                        }
                    Toggle("Launch at login", isOn: launchAtLoginBinding)
                        .disabled(!stayInMenuBar)
                        .onChange(of: launchAtLogin) { _, on in
                            do { on ? try SMAppService.mainApp.register() : try SMAppService.mainApp.unregister() }
                            catch { NSLog("OpenShot: launch at login failed: \(error)") }
                        }
                } header: {
                    Text("General")
                } footer: {
                    if !stayInMenuBar {
                        Text("Opening OpenShot-Y starts a capture. The app quits a few seconds after the preview and any editor or pin are closed; until then its menu bar icon works as usual. Your shortcuts keep working through a small background helper. Hold ⌥ while opening the app to get Settings instead.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            .formStyle(.grouped)
            .tabItem { Label("General", systemImage: "gearshape") }

            FilesPane()
                .tabItem { Label("Files", systemImage: "folder") }

            PrivacyPane()
                .tabItem { Label("Privacy", systemImage: "eye.slash") }

            Form {
                Section("Video") {
                    Picker("Frame rate", selection: $recordFPS) {
                        Text("30 fps").tag(30)
                        Text("60 fps").tag(60)
                    }
                    Toggle("Record microphone", isOn: $recordMic)
                    Toggle("Record system audio", isOn: $recordSystemAudio)
                    Toggle("Show cursor", isOn: $recordShowCursor)
                    Toggle("Highlight mouse clicks", isOn: $recordShowClicks)
                    Toggle("Show keystrokes", isOn: $recordShowKeystrokes)
                        .help("Needs Accessibility permission. Shown in area and full-display recordings.")
                    Toggle("Show webcam overlay", isOn: $recordWebcam)
                        .help("Draggable camera bubble. Shown in area and full-display recordings.")
                }
                Section("GIF") {
                    Picker("Frame rate", selection: $gifFPS) {
                        Text("10 fps").tag(10)
                        Text("15 fps").tag(15)
                        Text("24 fps").tag(24)
                    }
                    Picker("Max width", selection: $gifMaxWidth) {
                        Text("640 px").tag(640.0)
                        Text("960 px").tag(960.0)
                        Text("1280 px").tag(1280.0)
                    }
                }
            }
            .formStyle(.grouped)
            .tabItem { Label("Recording", systemImage: "record.circle") }

            ShortcutsPane()
            .tabItem { Label("Shortcuts", systemImage: "keyboard") }
        }
        .frame(width: 520, height: 640)
    }

    /// A full-width Retina capture (2880 × 1800 px at 2×) as it would be saved.
    private var exportExample: String {
        let size = ExportSize(rawValue: exportSize) ?? .full
        let f = size.factor(width: 2880, scale: 2, maxWidth: exportMaxWidth)
        return "2880 × 1800 → \(Int((2880 * f).rounded())) × \(Int((1800 * f).rounded())) px"
    }

    private func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.directoryURL = URL(fileURLWithPath: saveDirectory)
        if panel.runModal() == .OK, let url = panel.url { saveDirectory = url.path }
    }
}

@MainActor
enum SettingsWindowController {
    private static var window: NSWindow?

    static func show() {
        if window == nil {
            let w = NSWindow(contentViewController: NSHostingController(rootView: SettingsView()))
            w.title = "OpenShot-Y Settings"
            w.styleMask = [.titled, .closable]
            w.isReleasedWhenClosed = false
            w.center()
            window = w
        }
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
    }
}

struct ShortcutsPane: View {
    @ObservedObject private var store = ShortcutStore.shared
    @AppStorage("defaultCaptureMode") private var defaultCaptureMode = "area"

    var body: some View {
        Form {
            Section {
                Picker("Starts in", selection: $defaultCaptureMode) {
                    ForEach(PickerOption.all.filter { $0.action != .fullscreen }) { opt in
                        Label(opt.action.title, systemImage: opt.symbol).tag(opt.action.rawValue)
                    }
                    Divider()
                    Text("Last used mode").tag(DefaultCaptureMode.lastUsed)
                }
                LabeledContent(ShortcutAction.allInOne.title) { ShortcutRecorderButton(action: .allInOne, store: store) }
            } header: {
                Text("All-in-One")
            } footer: {
                Text("One shortcut opens the capture overlay already in this mode, so you can drag right away. Press 1–8 or click the bar to switch modes first.")
                    .font(.caption).foregroundStyle(.secondary)
            }

            Section {
                ForEach(ShortcutAction.allCases.filter { $0 != .allInOne }) { a in
                    LabeledContent(a.title) { ShortcutRecorderButton(action: a, store: store) }
                }
            } header: {
                Text("Global shortcuts")
            } footer: {
                Text("Click a shortcut, then press the new keys (with ⌘, ⌥ or ⌃, or a function key). Esc cancels.")
                    .font(.caption).foregroundStyle(.secondary)
            }

            Section {
                ForEach(OverlayKey.allCases) { o in
                    LabeledContent(o.title) { OverlayKeyRecorderButton(key: o, store: store) }
                }
                LabeledContent("Pick a mode (All-in-One)") { Text("1 – 8").monospaced().foregroundStyle(.secondary) }
                LabeledContent("Square selection") { Text("hold ⇧").monospaced().foregroundStyle(.secondary) }
                LabeledContent("Cancel") { Text("⎋").monospaced().foregroundStyle(.secondary) }
            } header: {
                Text("While capturing")
            } footer: {
                HStack {
                    Text("Single keys, no modifier needed.").font(.caption).foregroundStyle(.secondary)
                    Spacer()
                    Button("Restore All Defaults") { store.resetAll() }
                }
            }

            Section("Quick Access overlay") {
                Text("Hover for Copy / Save / Annotate / Pin. Drag the thumbnail into any app.\nSwipe sideways on the trackpad to dismiss. Double-click to annotate (videos open the trimmer).")
                    .font(.callout).foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .onDisappear { store.endRecording() }
    }
}

struct ShortcutRecorderButton: View {
    let action: ShortcutAction
    @ObservedObject var store: ShortcutStore

    var body: some View {
        HStack(spacing: 6) {
            Button {
                if store.recording == action { store.endRecording() } else { store.beginRecording(action) }
            } label: {
                Text(store.recording == action ? "Type shortcut…" : (store.combo(action)?.display ?? "None"))
                    .monospaced()
                    .frame(minWidth: 110)
            }
            Button { store.set(action, nil) } label: { Image(systemName: "xmark.circle.fill") }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                .help("Remove shortcut")
                .opacity(store.combo(action) == nil ? 0 : 1)
        }
    }
}

struct OverlayKeyRecorderButton: View {
    let key: OverlayKey
    @ObservedObject var store: ShortcutStore

    var body: some View {
        Button {
            if store.recordingOverlay == key { store.endRecording() } else { store.beginRecordingOverlay(key) }
        } label: {
            Text(store.recordingOverlay == key ? "Press a key…" : store.overlayKey(key).display)
                .monospaced()
                .frame(minWidth: 110)
        }
        .padding(.trailing, 22)
    }
}

struct FilesPane: View {
    @AppStorage("saveDirectory") private var saveDirectory = ""
    @AppStorage("nameTemplate") private var nameTemplate = Naming.defaultTemplate
    @AppStorage("folderOrganization") private var folderOrganization = "none"
    @AppStorage("cleanupDays") private var cleanupDays = 0

    private var example: String {
        Naming.baseName(template: nameTemplate, kind: "Screenshot",
                        context: CaptureContext(app: "Safari", window: "Apple Developer")) + ".png"
    }
    private var exampleNoWindow: String {
        Naming.baseName(template: nameTemplate, kind: "Screenshot", context: CaptureContext(app: "Finder", window: nil)) + ".png"
    }
    private var folderExample: String {
        let root = (saveDirectory as NSString).lastPathComponent
        switch folderOrganization {
        case "day": return "\(root) › 2026-11-11 › …"
        case "month": return "\(root) › 2026-11 › …"
        case "app": return "\(root) › Safari › …"
        default: return "\(root) › …"
        }
    }

    var body: some View {
        Form {
            Section {
                TextField("Name", text: $nameTemplate)
                    .font(.body.monospaced())
                HStack(spacing: 6) {
                    ForEach(Naming.tokens, id: \.self) { t in
                        Button(t) { nameTemplate += (nameTemplate.hasSuffix(" ") || nameTemplate.isEmpty ? "" : " ") + t }
                            .controlSize(.small)
                    }
                    Spacer()
                    Button("Reset") { nameTemplate = Naming.defaultTemplate }.controlSize(.small)
                }
                LabeledContent("Example") {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(example)
                        Text(exampleNoWindow)
                    }
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                }
            } header: {
                Text("File names")
            } footer: {
                Text("{app} and {window} come from what you captured. Missing ones are left out, along with the dash next to them.")
                    .font(.caption).foregroundStyle(.secondary)
            }

            Section("Folders") {
                Picker("Organize into", selection: $folderOrganization) {
                    Text("One folder").tag("none")
                    Text("A folder per day").tag("day")
                    Text("A folder per month").tag("month")
                    Text("A folder per app").tag("app")
                }
                LabeledContent("Result") { Text(folderExample).font(.caption.monospaced()).foregroundStyle(.secondary) }
            }

            Section {
                Picker("Move old captures to Trash", selection: $cleanupDays) {
                    Text("Never").tag(0)
                    Text("After 1 day").tag(1)
                    Text("After 7 days").tag(7)
                    Text("After 30 days").tag(30)
                    Text("After 90 days").tag(90)
                }
                HStack {
                    Button("Clean Up Now…") { Cleanup.runManually() }
                    Button("Tidy Desktop Screenshots…") { DesktopTidy.run() }
                }
            } header: {
                Text("Cleanup")
            } footer: {
                Text("Cleanup only touches files OpenShot-Y saved in your save folder, and moves them to the Trash so you can restore them. Tidy Desktop moves macOS and OpenShot-Y screenshots from the Desktop into Pictures › Screenshots, a folder per month.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }
}

struct PrivacyPane: View {
    @AppStorage("autoRedact") private var autoRedact = false
    @AppStorage("redactStyle") private var redactStyle = "box"

    var body: some View {
        Form {
            Section {
                Toggle("Redact automatically after every screenshot", isOn: $autoRedact)
                Picker("Style", selection: $redactStyle) {
                    ForEach(Redactor.Style.allCases) { Text($0.label).tag($0.rawValue) }
                }
                .pickerStyle(.segmented)
            } header: {
                Text("Auto-redact")
            } footer: {
                Text("In the editor, click Redact (⇧⌘R) to cover sensitive text with boxes you can still move or delete. Automatic mode hides it for good before the screenshot is copied or saved. Text is read on this Mac only. Black box is the safest style: pixelated or blurred short text can sometimes be reconstructed.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Section("Look for") {
                ForEach(Redactor.Category.allCases) { RedactCategoryToggle(category: $0) }
            }
        }
        .formStyle(.grouped)
    }
}

struct RedactCategoryToggle: View {
    let category: Redactor.Category
    @AppStorage private var on: Bool

    init(category: Redactor.Category) {
        self.category = category
        _on = AppStorage(wrappedValue: true, category.prefKey)
    }

    var body: some View { Toggle(category.label, isOn: $on) }
}
