import AppKit
import AVFoundation
import ApplicationServices
import SwiftUI

private func makeOverlayPanel(frame: CGRect) -> NSPanel {
    let p = NSPanel(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    p.isOpaque = false
    p.backgroundColor = .clear
    p.level = .statusBar
    p.hidesOnDeactivate = false
    p.isReleasedWhenClosed = false
    p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
    return p
}

// MARK: Keystrokes

final class KeystrokeModel: ObservableObject {
    @Published var text = ""
}

struct KeystrokeView: View {
    @ObservedObject var model: KeystrokeModel

    var body: some View {
        VStack {
            Spacer()
            if !model.text.isEmpty {
                Text(model.text)
                    .font(.system(size: 26, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .truncationMode(.head)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 10)
                    .background(.black.opacity(0.75), in: RoundedRectangle(cornerRadius: 12))
                    .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .animation(.easeOut(duration: 0.15), value: model.text.isEmpty)
    }
}

/// Shows pressed keys at the bottom of the recorded region. Needs Accessibility permission for the global key monitor.
@MainActor
final class KeystrokeOverlay {
    private(set) var panel: NSPanel?
    private var monitor: Any?
    private let model = KeystrokeModel()
    private var clearTask: Task<Void, Never>?
    private var typing = false

    func start(region: CGRect) {
        let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        if !AXIsProcessTrustedWithOptions(opts) {
            Toast.show("Allow OpenShot-Y in Accessibility settings to show keystrokes", symbol: "keyboard", duration: 3)
        }
        let h: CGFloat = 90
        let p = makeOverlayPanel(frame: CGRect(x: region.minX, y: region.minY + 20, width: region.width, height: h))
        p.ignoresMouseEvents = true
        p.contentView = NSHostingView(rootView: KeystrokeView(model: model))
        p.orderFrontRegardless()
        panel = p
        monitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] e in
            let code = e.keyCode
            let flags = e.modifierFlags.intersection([.command, .option, .control, .shift])
            let chars = e.charactersIgnoringModifiers ?? ""
            Task { @MainActor in self?.handle(code: code, flags: flags, chars: chars) }
        }
    }

    private func handle(code: UInt16, flags: NSEvent.ModifierFlags, chars: String) {
        let combo = !flags.intersection([.command, .option, .control]).isEmpty
        let name = KeyCombo.keyName(code)
        if combo || name.count > 1 || chars.isEmpty {
            model.text = KeyCombo(keyCode: UInt32(code), carbonMods: KeyCombo.carbon(from: flags), key: name).display
            typing = false
        } else {
            // Plain typing accumulates into a running line.
            let ch = chars == " " ? "␣" : chars
            model.text = typing ? String((model.text + ch).suffix(40)) : ch
            typing = true
        }
        clearTask?.cancel()
        clearTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(1.5))
            guard !Task.isCancelled else { return }
            self?.model.text = ""
            self?.typing = false
        }
    }

    func stop() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        clearTask?.cancel()
        panel?.orderOut(nil)
        panel = nil
    }
}

// MARK: Webcam

/// Draggable circular camera bubble, placed in the bottom-right of the recorded region.
@MainActor
final class WebcamOverlay {
    private(set) var panel: NSPanel?
    private let session = AVCaptureSession()

    func start(region: CGRect) async {
        var granted = AVCaptureDevice.authorizationStatus(for: .video) == .authorized
        if AVCaptureDevice.authorizationStatus(for: .video) == .notDetermined {
            granted = await AVCaptureDevice.requestAccess(for: .video)
        }
        guard granted else {
            Toast.show("Camera access is off for OpenShot-Y", symbol: "video.slash", duration: 3)
            return
        }
        guard let device = AVCaptureDevice.default(for: .video),
              let input = try? AVCaptureDeviceInput(device: device),
              session.canAddInput(input) else {
            Toast.show("No camera found", symbol: "video.slash")
            return
        }
        session.beginConfiguration()
        session.sessionPreset = .medium
        session.addInput(input)
        session.commitConfiguration()

        let size = min(200, max(120, min(region.width, region.height) * 0.25))
        let frame = CGRect(x: region.maxX - size - 24, y: region.minY + 24, width: size, height: size)
        let p = makeOverlayPanel(frame: frame)
        p.hasShadow = true
        p.isMovableByWindowBackground = true

        let view = NSView(frame: CGRect(origin: .zero, size: frame.size))
        view.wantsLayer = true
        view.layer?.cornerRadius = size / 2
        view.layer?.masksToBounds = true
        view.layer?.borderWidth = 3
        view.layer?.borderColor = NSColor.white.withAlphaComponent(0.9).cgColor
        let preview = AVCaptureVideoPreviewLayer(session: session)
        preview.videoGravity = .resizeAspectFill
        preview.frame = view.bounds
        preview.autoresizingMask = [.layerWidthSizable, .layerHeightSizable]
        if let conn = preview.connection, conn.isVideoMirroringSupported {
            conn.automaticallyAdjustsVideoMirroring = false
            conn.isVideoMirrored = true
        }
        view.layer?.addSublayer(preview)
        p.contentView = view
        p.orderFrontRegardless()
        panel = p

        let s = session
        DispatchQueue.global(qos: .userInitiated).async { s.startRunning() }
    }

    func stop() {
        let s = session
        DispatchQueue.global(qos: .userInitiated).async { s.stopRunning() }
        panel?.orderOut(nil)
        panel = nil
    }
}
