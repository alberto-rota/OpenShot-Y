import AppKit

/// Entry point for every capture action (menu and hotkeys).
@MainActor
final class CaptureCoordinator {
    static let shared = CaptureCoordinator()

    var onRecordingStateChange: ((Bool) -> Void)?

    private var busy = false
    private var lastArea: (displayID: CGDirectDisplayID, rect: CGRect, context: CaptureContext)?
    private var recording: RecordingSession?

    /// No capture flow or recording in progress.
    var isIdle: Bool { !busy && recording == nil }

    /// Runs one capture flow at a time; blocked while recording.
    private func run(_ op: @escaping @MainActor () async -> Void) {
        guard !busy, recording == nil else { return }
        busy = true
        Task { @MainActor in
            await op()
            self.busy = false
        }
    }

    // MARK: Entry points

    /// All-in-One: the overlay opens in the default mode, ready to capture, with a bar to switch modes.
    func allInOne() { run { await self.selectAndRoute(DefaultCaptureMode.current, modeBar: true) } }

    func captureArea() { run { await self.selectAndRoute(.area) } }
    func captureDetect() { run { await self.selectAndRoute(.detect) } }
    func captureWindow() { run { await self.selectAndRoute(.window) } }
    func scrollingCapture() { run { await self.selectAndRoute(.scrolling) } }
    func captureText() { run { await self.selectAndRoute(.ocr) } }
    func captureWithTimer(_ seconds: Int) { run { await self.selectAndRoute(.timer, timerSeconds: seconds) } }

    func toggleRecording(gif: Bool) {
        if let session = recording {
            Task { await session.stop(discard: false) }
            return
        }
        run { await self.selectAndRoute(gif ? .recordGIF : .record) }
    }

    func captureFullscreen() {
        run {
            let screen = NSScreen.underMouse
            do {
                let (img, scale) = try await ScreenCapture.captureDisplay(screen.displayID, rect: nil, showCursor: Prefs.showCursor)
                self.deliver(img, scale: scale, context: .frontmost())
            } catch { self.report(error) }
        }
    }

    func capturePreviousArea() {
        guard let last = lastArea else { captureArea(); return }
        run {
            do {
                let (img, scale) = try await ScreenCapture.captureDisplay(last.displayID, rect: last.rect, showCursor: false)
                self.deliver(img, scale: scale, balance: true, context: last.context)
            } catch { self.report(error) }
        }
    }

    // MARK: Routing

    private func selectAndRoute(_ intent: ShortcutAction, modeBar: Bool = false, timerSeconds: Int = Prefs.selfTimerSeconds) async {
        guard let sel = await SelectionOverlay.select(intent: intent, freeze: Prefs.freezeScreen,
                                                      modeBar: modeBar, timerSeconds: timerSeconds) else { return }
        if modeBar { DefaultCaptureMode.remember(sel.intent == .window && intent == .area ? .area : sel.intent) }
        switch sel.intent {
        case .scrolling: await scroll(sel)
        case .timer: await timer(sel, seconds: timerSeconds)
        case .ocr: await recognizeText(sel)
        case .record: await startRecording(sel, gif: false)
        case .recordGIF: await startRecording(sel, gif: true)
        default: await screenshot(sel)
        }
    }

    private func screenshot(_ sel: SelectionResult) async {
        do {
            if let wid = sel.windowID {
                let (img, scale) = try await ScreenCapture.captureWindow(id: wid, shadow: Prefs.windowShadow)
                deliver(img, scale: scale, context: .window(wid))
                return
            }
            let ctx: CaptureContext = sel.isFullDisplay ? .frontmost() : .from(sel)
            if !sel.isFullDisplay { lastArea = (sel.displayID, sel.rect, ctx) }
            let balance = !sel.isFullDisplay && sel.intent.supportsAutoPad
            if let img = sel.croppedFrozen() {
                deliver(img, scale: sel.screen.backingScaleFactor, balance: balance, padding: sel.padding, context: ctx)
            } else {
                let (img, scale) = try await ScreenCapture.captureDisplay(sel.displayID, rect: sel.isFullDisplay ? nil : sel.rect,
                                                                          showCursor: sel.isFullDisplay && Prefs.showCursor)
                deliver(img, scale: scale, balance: balance, padding: sel.padding, context: ctx)
            }
        } catch { report(error) }
    }

    /// Count down, then capture what is on screen at that moment.
    private func timer(_ sel: SelectionResult, seconds: Int) async {
        let region = sel.screen.cocoaRect(fromLocal: sel.rect)
        guard await Countdown.run(seconds: seconds, region: region) else { return }
        let ctx = CaptureContext.from(sel)   // what is under the area when the shot is taken
        do {
            if let wid = sel.windowID {
                let (img, scale) = try await ScreenCapture.captureWindow(id: wid, shadow: Prefs.windowShadow)
                deliver(img, scale: scale, context: ctx)
            } else {
                if !sel.isFullDisplay { lastArea = (sel.displayID, sel.rect, ctx) }
                let (img, scale) = try await ScreenCapture.captureDisplay(sel.displayID, rect: sel.isFullDisplay ? nil : sel.rect,
                                                                          showCursor: Prefs.showCursor)
                deliver(img, scale: scale, context: ctx)
            }
        } catch { report(error) }
    }

    private func recognizeText(_ sel: SelectionResult) async {
        var image = sel.croppedFrozen()
        if image == nil {
            image = try? await ScreenCapture.captureDisplay(sel.displayID, rect: sel.isFullDisplay ? nil : sel.rect, showCursor: false).0
        }
        guard let image else { return }
        let text = await OCR.recognize(image)
        if text.isEmpty {
            Toast.show("No text found", symbol: "text.magnifyingglass")
        } else {
            Clipboard.copy(text: text)
            let lines = text.split(separator: "\n").count
            Toast.show("Copied \(lines) line\(lines == 1 ? "" : "s") of text", symbol: "text.viewfinder")
        }
    }

    private func scroll(_ sel: SelectionResult) async {
        let session = ScrollingCaptureSession(selection: sel)
        guard let image = await session.run() else { return }
        deliver(image, scale: sel.screen.backingScaleFactor, context: .from(sel))
    }

    private func startRecording(_ sel: SelectionResult, gif: Bool) async {
        let session = RecordingSession(selection: sel, gif: gif)
        session.onFinish = { [weak self] item in
            guard let self else { return }
            self.recording = nil
            self.onRecordingStateChange?(false)
            if let item { OutputPipeline.handle(item) }
        }
        do {
            try await session.start()
            recording = session
            onRecordingStateChange?(true)
        } catch {
            report(error)
        }
    }

    // MARK: Helpers

    /// - Parameter padding: margin in pixels chosen while selecting (scroll wheel); nil = automatic.
    private func deliver(_ image: CGImage, scale: CGFloat, balance: Bool = false, padding: CGFloat? = nil, context: CaptureContext) {
        Sound.shutterIfEnabled()
        var img = image
        // Silent on failure: most captures (photos, busy UIs) simply have no solid background.
        if balance, Prefs.autoBalancePadding,
           case .success(let r) = AutoPadding.balance(image, padding: padding, minPadding: padding == nil ? 16 * scale : 0) {
            img = r.image
        }
        guard Prefs.autoRedact else {
            let item = CaptureItem(image: img, scale: scale)
            item.context = context
            OutputPipeline.handle(item)
            return
        }
        // Auto-redact: hide sensitive text permanently before anything is copied or saved.
        let base = img
        Task { @MainActor in
            let found = await Redactor.detect(in: base)
            let item = CaptureItem(image: Redactor.burn(found, into: base, scale: scale, style: Prefs.redactStyle), scale: scale)
            item.context = context
            OutputPipeline.handle(item)
            if !found.isEmpty { Toast.show("Redacted \(Redactor.summary(found))", symbol: "eye.slash", duration: 2.5) }
        }
    }

    private func report(_ error: Error) {
        NSLog("OpenShot: \(error)")
        if !CGPreflightScreenCaptureAccess() {
            Toast.show("Grant Screen Recording permission in System Settings", symbol: "lock.shield", duration: 3)
            CGRequestScreenCaptureAccess()
        } else {
            Toast.show("Capture failed: \(error.localizedDescription)", symbol: "exclamationmark.triangle", duration: 3)
        }
    }
}
