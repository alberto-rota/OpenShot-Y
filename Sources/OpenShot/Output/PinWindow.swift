import AppKit

/// Always-on-top floating screenshot. Drag to move, scroll to resize, double-click or Esc to close.
final class PinWindow: NSPanel {
    private static var pins: [PinWindow] = []
    let item: CaptureItem

    static func pin(_ item: CaptureItem) {
        let w = PinWindow(item: item)
        pins.append(w)
        w.makeKeyAndOrderFront(nil)
        NSApp.activate()
    }

    init(item: CaptureItem) {
        self.item = item
        var size = item.pointSize
        let vf = NSScreen.underMouse.visibleFrame
        let k = min(1, (vf.width * 0.7) / size.width, (vf.height * 0.7) / size.height)
        size = CGSize(width: size.width * k, height: size.height * k)
        let origin = CGPoint(x: vf.midX - size.width / 2, y: vf.midY - size.height / 2)
        super.init(contentRect: CGRect(origin: origin, size: size),
                   styleMask: [.borderless, .nonactivatingPanel, .resizable], backing: .buffered, defer: false)
        level = .floating
        isFloatingPanel = true
        hidesOnDeactivate = false
        isMovableByWindowBackground = true
        hasShadow = true
        isOpaque = false
        backgroundColor = .clear
        isReleasedWhenClosed = false
        contentAspectRatio = size
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        contentView = PinView(item: item)
    }

    override var canBecomeKey: Bool { true }

    override func close() {
        super.close()
        PinWindow.pins.removeAll { $0 === self }
    }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == 53 { close() } else { super.keyDown(with: event) }
    }

    func resize(by factor: CGFloat) {
        let f = frame
        let w = max(60, f.width * factor)
        let h = w * f.height / f.width
        setFrame(CGRect(x: f.midX - w / 2, y: f.midY - h / 2, width: w, height: h), display: true)
    }
}

final class PinView: NSView {
    private let item: CaptureItem

    init(item: CaptureItem) {
        self.item = item
        super.init(frame: .zero)
        wantsLayer = true
        layer?.cornerRadius = 6
        layer?.masksToBounds = true
        layer?.borderWidth = 1
        layer?.borderColor = NSColor.white.withAlphaComponent(0.25).cgColor
    }

    required init?(coder: NSCoder) { fatalError() }

    override var mouseDownCanMoveWindow: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        item.nsImage.draw(in: bounds, from: .zero, operation: .copy, fraction: 1)
    }

    override func mouseDown(with event: NSEvent) {
        if event.clickCount == 2 {
            window?.close()
        } else {
            window?.performDrag(with: event)
        }
    }

    override func scrollWheel(with event: NSEvent) {
        let delta = event.hasPreciseScrollingDeltas ? event.scrollingDeltaY * 0.005 : event.scrollingDeltaY * 0.05
        (window as? PinWindow)?.resize(by: 1 + delta)
    }

    override func magnify(with event: NSEvent) {
        (window as? PinWindow)?.resize(by: 1 + event.magnification)
    }

    override func menu(for event: NSEvent) -> NSMenu? {
        let m = NSMenu()
        func add(_ t: String, _ s: Selector, tag: Int = 0) {
            let i = NSMenuItem(title: t, action: s, keyEquivalent: "")
            i.target = self
            i.tag = tag
            m.addItem(i)
        }
        add("Copy", #selector(copyImage))
        add("Save", #selector(saveImage))
        add("Annotate", #selector(annotate))
        m.addItem(.separator())
        for pct in [100, 75, 50, 25] { add("Opacity \(pct)%", #selector(setOpacity(_:)), tag: pct) }
        add("Actual Size", #selector(actualSize))
        m.addItem(.separator())
        add("Close", #selector(closePin))
        return m
    }

    @objc private func copyImage() { Clipboard.copy(item); Toast.show("Copied to clipboard") }
    @objc private func saveImage() { if ImageFiles.save(item, overwrite: false) != nil { Toast.show("Saved") } }
    @objc private func annotate() { EditorWindowController.open(item); window?.close() }
    @objc private func setOpacity(_ sender: NSMenuItem) { window?.alphaValue = CGFloat(sender.tag) / 100 }
    @objc private func closePin() { window?.close() }
    @objc private func actualSize() {
        guard let w = window else { return }
        let s = item.pointSize
        let f = w.frame
        w.setFrame(CGRect(x: f.midX - s.width / 2, y: f.midY - s.height / 2, width: s.width, height: s.height), display: true)
    }
}
