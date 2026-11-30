import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// Margin, background and layout sections of the editor sidebar. Every change shows on the canvas at once.
struct EditorInspector: View {
    @ObservedObject var model: EditorModel

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            marginsSection
            Divider()
            backgroundSection
            Divider()
            windowSection
            Divider()
            glassSection
            if model.backdrop.isActive {
                Divider()
                layoutSection
            }
        }
    }

    // MARK: Margins

    private var marginsSection: some View {
        SidebarSection("Even Margins", symbol: "rectangle.center.inset.filled", accessory: AnyView(
            Toggle("", isOn: Binding(get: { model.isBalanced }, set: { _ in model.toggleBalance() }))
                .toggleStyle(.switch).controlSize(.small).labelsHidden()
                .keyboardShortcut("b", modifiers: [.command, .shift])
                .help("Equal margins around the content (⇧⌘B)"))) {
            if model.isBalanced {
                sliderRow("Margin", value: Binding(get: { model.balanceMargin }, set: { model.setBalanceMargin($0) }),
                          range: 0...200, unit: "pt")
                HStack {
                    ForEach([0, 8, 16, 32, 64], id: \.self) { v in
                        chip("\(v)", selected: Int(model.balanceMargin) == v) { model.setBalanceMargin(CGFloat(v)) }
                    }
                    chip("Auto", selected: model.balanceMargin == model.autoMargin) { model.setBalanceMargin(model.autoMargin) }
                }
            } else {
                caption("Finds the content on a solid background and gives it the same margin on every side.")
            }
        }
    }

    // MARK: Background

    private var backgroundSection: some View {
        SidebarSection("Background", symbol: "photo.on.rectangle", accessory: AnyView(
            Toggle("", isOn: $model.backdrop.enabled).toggleStyle(.switch).controlSize(.small).labelsHidden()
                .keyboardShortcut("b", modifiers: [.command, .option])
                .help("Show the image on a background (⌥⌘B)"))) {

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 3), spacing: 6) {
                ForEach(Backdrop.Fill.allCases) { f in
                    let selected = model.backdrop.enabled && model.backdrop.fill == f
                    Button { set(\.fill, f) } label: {
                        VStack(spacing: 3) {
                            Image(systemName: f.symbol).font(.system(size: 14)).frame(height: 16)
                            Text(f.label).font(.system(size: 10.5))
                        }
                        .frame(maxWidth: .infinity, minHeight: 42)
                        .foregroundStyle(selected ? Color.white : Color.primary)
                        .background(selected ? Color.accentColor : Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 7))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .help(f.help)
                }
            }

            switch model.backdrop.fill {
            case .gradient: gradientControls
            case .solid: solidControls
            case .image: imageControls
            case .wallpaper: wallpaperControls
            case .blur:
                sliderRow("Blur", value: bind(\.blurStrength), range: 4...120, unit: "pt")
                caption("A soft, blurred copy of the screenshot fills the background.")
            case .none:
                caption("Transparent around the image: keeps padding, corners and shadow. Needs PNG.")
            }
        }
    }

    private var gradientControls: some View {
        VStack(alignment: .leading, spacing: 10) {
            Picker("", selection: bind(\.gradientStyle)) {
                ForEach(Backdrop.GradientStyle.allCases) { Text($0.label).tag($0) }
            }
            .pickerStyle(.segmented).labelsHidden()
            .help("Linear, a radial glow, or soft mesh-like blobs of the colors")
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(28), spacing: 7), count: 7), spacing: 7) {
                ForEach(Backdrop.presets.indices, id: \.self) { i in
                    gradientSwatch(Backdrop.presets[i].colors, selected: model.backdrop.preset == i)
                        .onTapGesture { set(\.preset, i); set(\.fill, .gradient) }
                        .help(Backdrop.presets[i].name)
                }
                gradientSwatch(model.backdrop.customColors, selected: model.backdrop.preset == -1)
                    .overlay(Image(systemName: "slider.horizontal.3").font(.system(size: 10, weight: .bold)).foregroundStyle(.white).shadow(radius: 1))
                    .onTapGesture { set(\.preset, -1); set(\.fill, .gradient) }
                    .help("Your own colors")
            }
            if model.backdrop.preset == -1 {
                HStack(spacing: 8) {
                    Text("Colors").frame(width: 58, alignment: .leading)
                    ColorPicker("", selection: colorBinding(\.customColors[0])).labelsHidden()
                    Button { set(\.customColors, model.backdrop.customColors.reversed()) } label: {
                        Image(systemName: "arrow.left.arrow.right")
                    }
                    .buttonStyle(.borderless).help("Swap colors")
                    ColorPicker("", selection: colorBinding(\.customColors[1])).labelsHidden()
                }
            }
            HStack(spacing: 8) {
                sliderRow("Angle", value: bind(\.angle), range: 0...360, unit: "°")
                Button { set(\.angle, (model.backdrop.angle + 45).truncatingRemainder(dividingBy: 360)) } label: {
                    Image(systemName: "rotate.right")
                }
                .buttonStyle(.borderless).help("Rotate 45°")
            }
        }
    }

    private var solidControls: some View {
        VStack(alignment: .leading, spacing: 10) {
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(28), spacing: 7), count: 7), spacing: 7) {
                ForEach(Backdrop.solidSwatches, id: \.self) { c in
                    RoundedRectangle(cornerRadius: 6).fill(c.color)
                        .frame(width: 28, height: 28)
                        .overlay(RoundedRectangle(cornerRadius: 6).stroke(model.backdrop.solid == c ? Color.accentColor : Color.gray.opacity(0.4),
                                                                          lineWidth: model.backdrop.solid == c ? 2.5 : 1))
                        .onTapGesture { set(\.solid, c) }
                }
            }
            HStack {
                Text("Custom")
                Spacer()
                ColorPicker("", selection: colorBinding(\.solid), supportsOpacity: true).labelsHidden()
            }
        }
    }

    private var imageControls: some View {
        VStack(alignment: .leading, spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .strokeBorder(style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                    .foregroundStyle(Color.secondary.opacity(0.6))
                if let p = model.backdrop.imagePath, let cg = Backdrop.loadImage(p) {
                    Image(decorative: cg, scale: 1).resizable().aspectRatio(contentMode: .fill)
                        .frame(height: 84).clipShape(RoundedRectangle(cornerRadius: 6)).padding(4)
                } else {
                    VStack(spacing: 4) {
                        Image(systemName: "photo.badge.plus").font(.system(size: 20))
                        Text("Drop an image here").font(.caption)
                    }
                    .foregroundStyle(.secondary)
                }
            }
            .frame(height: 92)
            .contentShape(Rectangle())
            .onTapGesture { model.chooseBackgroundImage() }
            .onDrop(of: [.fileURL, .image], isTargeted: nil) { model.dropBackgroundImage($0) }

            HStack {
                Button("Choose…") { model.chooseBackgroundImage() }
                Button("Paste") { model.pasteBackgroundImage() }
                    .disabled(!NSPasteboard.general.canReadObject(forClasses: [NSImage.self, NSURL.self], options: nil))
                    .help("Use the image on the clipboard")
            }
            .controlSize(.small)

            if model.backdrop.recentImages.count > 1 {
                Text("Recent").font(.caption).foregroundStyle(.secondary)
                LazyVGrid(columns: Array(repeating: GridItem(.fixed(52), spacing: 6), count: 4), spacing: 6) {
                    ForEach(model.backdrop.recentImages, id: \.self) { p in
                        if let cg = Backdrop.loadImage(p) {
                            Image(decorative: cg, scale: 1).resizable().aspectRatio(contentMode: .fill)
                                .frame(width: 52, height: 36).clipShape(RoundedRectangle(cornerRadius: 5))
                                .overlay(RoundedRectangle(cornerRadius: 5).stroke(model.backdrop.imagePath == p ? Color.accentColor : .clear, lineWidth: 2))
                                .onTapGesture { model.backdrop.useImage(p) }
                        }
                    }
                }
            }
            sliderRow("Blur", value: bind(\.blur), range: 0...80, unit: "pt")
        }
    }

    @ViewBuilder
    private var wallpaperControls: some View {
        if Backdrop.wallpaperAvailable {
            sliderRow("Blur", value: bind(\.blur), range: 0...80, unit: "pt")
            caption("Uses the desktop picture of the screen the pointer is on.")
        } else {
            caption("Your desktop picture couldn't be read or captured (Screen Recording permission is needed), so the gradient is used. Choose Image to pick a picture instead.")
        }
    }

    // MARK: Window

    private var windowSection: some View {
        SidebarSection("Window", symbol: "macwindow", accessory: AnyView(
            Toggle("", isOn: frameBind(\.window)).toggleStyle(.switch).controlSize(.small).labelsHidden()
                .help("Put the screenshot in a macOS window"))) {
            if model.backdrop.window {
                HStack {
                    Text("Title").frame(width: 58, alignment: .leading)
                    TextField("Window title", text: frameBind(\.windowTitle)).textFieldStyle(.roundedBorder)
                }
                HStack {
                    Text("Look").frame(width: 58, alignment: .leading)
                    Picker("", selection: frameBind(\.windowAppearance)) {
                        ForEach(Backdrop.WindowAppearance.allCases) { Text($0.label).tag($0) }
                    }
                    .pickerStyle(.segmented).labelsHidden()
                }
                HStack {
                    Text("Buttons").frame(width: 58, alignment: .leading)
                    Picker("", selection: frameBind(\.lightsOnRight)) {
                        Text("Left").tag(false)
                        Text("Right").tag(true)
                    }
                    .pickerStyle(.segmented).labelsHidden()
                    .help("Where the red, yellow and green buttons sit")
                }
            } else {
                caption("Adds a title bar with the traffic lights and a title you can edit.")
            }
        }
    }

    // MARK: Glass

    private var glassSection: some View {
        SidebarSection("Glass Frame", symbol: "square.on.square.dashed", accessory: AnyView(
            Toggle("", isOn: Binding(get: { model.backdrop.glass > 0 },
                                     set: { set(\.glass, $0 ? 16 : 0, turnsOnBackground: false) }))
                .toggleStyle(.switch).controlSize(.small).labelsHidden()
                .help("A frosted, blurred border around the screenshot"))) {
            if model.backdrop.glass > 0 {
                sliderRow("Width", value: frameBind(\.glass), range: 4...64, unit: "pt")
            } else {
                caption("A frosted border that blurs the background behind it. Looks best on images, wallpaper and mesh gradients.")
            }
        }
    }

    // MARK: Layout

    private var layoutSection: some View {
        SidebarSection("Layout", symbol: "square.dashed") {
            sliderRow("Padding", value: frameBind(\.padding), range: 0...200, unit: "pt")
            sliderRow("Corners", value: frameBind(\.cornerRadius), range: 0...48, unit: "pt")
            sliderRow("Shadow", value: Binding(get: { model.backdrop.shadow * 100 }, set: { set(\.shadow, $0 / 100, turnsOnBackground: false) }),
                      range: 0...100, unit: "%")
            HStack {
                Text("Ratio").frame(width: 58, alignment: .leading)
                Picker("", selection: frameBind(\.aspect)) {
                    ForEach(Backdrop.Aspect.allCases) { Text($0.label).tag($0) }
                }
                .labelsHidden()
            }
            Toggle("Keep these settings for new images", isOn: $model.backdrop.keepOn)
                .controlSize(.small)
            caption("Background, window and glass are applied when you copy, save, pin or drag the image.")
        }
    }

    // MARK: Pieces

    private func caption(_ text: String) -> some View {
        Text(text).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
    }

    private func chip(_ label: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label).font(.system(size: 10.5, weight: .medium).monospacedDigit())
                .padding(.horizontal, 7).padding(.vertical, 3)
                .foregroundStyle(selected ? Color.white : Color.primary)
                .background(selected ? Color.accentColor : Color.primary.opacity(0.07), in: Capsule())
        }
        .buttonStyle(.plain)
    }

    private func sliderRow(_ label: String, value: Binding<CGFloat>, range: ClosedRange<CGFloat>, unit: String) -> some View {
        HStack(spacing: 8) {
            Text(label).frame(width: 58, alignment: .leading)
            Slider(value: value, in: range)
            Text("\(Int(value.wrappedValue.rounded()))\(unit == "°" || unit == "%" ? "" : " ")\(unit)")
                .font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                .frame(width: 42, alignment: .trailing)
        }
    }

    private func gradientSwatch(_ colors: [Backdrop.RGBA], selected: Bool) -> some View {
        RoundedRectangle(cornerRadius: 6)
            .fill(LinearGradient(colors: colors.map(\.color), startPoint: .topLeading, endPoint: .bottomTrailing))
            .frame(width: 28, height: 28)
            .overlay(RoundedRectangle(cornerRadius: 6).stroke(selected ? Color.accentColor : Color.gray.opacity(0.4), lineWidth: selected ? 2.5 : 1))
    }

    /// Changing a background setting turns the background on; window, glass and layout settings don't.
    private func set<T>(_ kp: WritableKeyPath<Backdrop, T>, _ value: T, turnsOnBackground: Bool = true) {
        var b = model.backdrop
        b[keyPath: kp] = value
        if turnsOnBackground { b.enabled = true }
        model.backdrop = b
    }

    private func bind<T>(_ kp: WritableKeyPath<Backdrop, T>) -> Binding<T> {
        Binding(get: { model.backdrop[keyPath: kp] }, set: { set(kp, $0) })
    }

    /// For window, glass and layout settings: leaves the background as it is.
    private func frameBind<T>(_ kp: WritableKeyPath<Backdrop, T>) -> Binding<T> {
        Binding(get: { model.backdrop[keyPath: kp] }, set: { set(kp, $0, turnsOnBackground: false) })
    }

    private func colorBinding(_ kp: WritableKeyPath<Backdrop, Backdrop.RGBA>) -> Binding<Color> {
        Binding(get: { model.backdrop[keyPath: kp].color }, set: { set(kp, Backdrop.RGBA(NSColor($0))) })
    }
}

// MARK: - Background images

extension EditorModel {
    func chooseBackgroundImage() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        panel.message = "Choose a background image"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        useBackgroundImage(Backdrop.importImage(at: url))
    }

    func pasteBackgroundImage() {
        let pb = NSPasteboard.general
        if let url = (pb.readObjects(forClasses: [NSURL.self], options: [.urlReadingContentsConformToTypes: [UTType.image.identifier]]) as? [URL])?.first {
            useBackgroundImage(Backdrop.importImage(at: url))
        } else if let img = (pb.readObjects(forClasses: [NSImage.self]) as? [NSImage])?.first {
            useBackgroundImage(Backdrop.importImage(img))
        } else {
            Toast.show("No image on the clipboard", symbol: "doc.on.clipboard")
        }
    }

    func dropBackgroundImage(_ providers: [NSItemProvider]) -> Bool {
        guard let p = providers.first else { return false }
        if p.canLoadObject(ofClass: URL.self) {
            _ = p.loadObject(ofClass: URL.self) { url, _ in
                guard let url else { return }
                DispatchQueue.main.async { MainActor.assumeIsolated { self.useBackgroundImage(Backdrop.importImage(at: url)) } }
            }
            return true
        }
        if p.canLoadObject(ofClass: NSImage.self) {
            p.loadObject(ofClass: NSImage.self) { obj, _ in
                guard let img = obj as? NSImage, let tiff = img.tiffRepresentation else { return }
                DispatchQueue.main.async {
                    MainActor.assumeIsolated { self.useBackgroundImage(NSImage(data: tiff).flatMap(Backdrop.importImage)) }
                }
            }
            return true
        }
        return false
    }

    private func useBackgroundImage(_ path: String?) {
        guard let path else { Toast.show("Couldn't read that image", symbol: "photo"); return }
        backdrop.useImage(path)
    }
}
