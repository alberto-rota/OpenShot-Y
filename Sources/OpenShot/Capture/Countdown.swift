import AppKit
import SwiftUI

final class CountdownModel: ObservableObject {
    @Published var remaining: Int
    var cancelled = false
    init(remaining: Int) { self.remaining = remaining }
}

struct CountdownView: View {
    @ObservedObject var model: CountdownModel
    let cancel: () -> Void

    var body: some View {
        VStack(spacing: 6) {
            Text("\(model.remaining)")
                .font(.system(size: 64, weight: .bold, design: .rounded))
                .monospacedDigit()
                .contentTransition(.numericText(countsDown: true))
                .animation(.snappy, value: model.remaining)
            Button("Cancel", action: cancel)
                .buttonStyle(.bordered)
                .controlSize(.small)
        }
        .foregroundStyle(.white)
        .frame(width: 150, height: 150)
        .background(.black.opacity(0.7), in: RoundedRectangle(cornerRadius: 28))
    }
}

/// Self-timer countdown shown over the selected region. Hidden before the capture is taken.
@MainActor
enum Countdown {
    /// Returns false if the user cancelled.
    static func run(seconds: Int, region: CGRect) async -> Bool {
        let model = CountdownModel(remaining: seconds)
        let panel = NSPanel(contentRect: CGRect(x: 0, y: 0, width: 150, height: 150),
                            styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.contentView = NSHostingView(rootView: CountdownView(model: model) { model.cancelled = true })
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.level = .screenSaver
        panel.isReleasedWhenClosed = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.setFrameOrigin(CGPoint(x: region.midX - 75, y: region.midY - 75))
        panel.orderFrontRegardless()
        // Esc cancels too, whichever app has focus.
        let esc = HotKeyManager.shared.claimEscape { model.cancelled = true }
        defer { HotKeyManager.shared.releaseEscape(esc) }

        let tick = NSSound(named: "Tink")
        for s in stride(from: seconds, to: 0, by: -1) {
            model.remaining = s
            tick?.stop(); tick?.play()
            for _ in 0..<10 {
                try? await Task.sleep(for: .milliseconds(100))
                if model.cancelled { panel.orderOut(nil); return false }
            }
        }
        panel.orderOut(nil)
        // Give the window server a moment so the countdown is not in the shot.
        try? await Task.sleep(for: .milliseconds(150))
        return true
    }
}
