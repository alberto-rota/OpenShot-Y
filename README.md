# OpenShot

A menu-bar screenshot and screen-recording app for macOS 15+ (formerly FrameGrab).
Swift 5 language mode, AppKit + SwiftUI + ScreenCaptureKit, no third-party dependencies, no network access.

User-facing docs: `site/` (open with `python3 -m http.server 8642 --directory site`, then http://localhost:8642).

## Features

| Area | What it does |
|---|---|
| Capture | Area (frozen screen, crosshair, 8x magnifier, pixel size label, Shift for square), window (hover highlight, captured independently of overlaps, optional shadow), fullscreen, previous area |
| Quick Access overlay | Stacked preview cards in the bottom-left or bottom-right corner (small/medium/large): Copy, Save / Show in Finder, Annotate, Pin, drag-and-drop into any app, trackpad swipe to dismiss, Restore Recently Closed, Close All, auto-close timer that pauses on hover |
| All-in-One | ⌥⇧0 opens the capture overlay already in the default mode (Settings › Shortcuts › Starts in: any mode or last used), with a bar to switch Area / Detect / Window / Screen / Scrolling / Timer / Text / Record / GIF (1–9, arrows, click) |
| Detect | ⌥⇧9: hover suggests a region (word, line, paragraph, button/card "box", section, panel, window, display) from the frozen image: anisotropic gap merging + background flood fill for containers, plus AX elements when trusted. Scroll / ↑↓ resize, click captures, the chosen size sticks while moving |
| Auto-padding | Previewed live while dragging an area and on the element Detect suggests (final frame, output size and margin); scroll or ↑↓ while dragging, ⌥-scroll / ⌥↑↓ / sideways swipe in Detect, or −/+ anywhere changes the margin, Delete goes back to automatic; the chosen margin sticks while moving. Toggle with B, the bar, the menu or a global shortcut. Detects the solid background and makes all four margins equal. In the editor: Margins toggle (⇧⌘B) with a live margin slider |
| Self-timer | Select an area/window/display, a 3/5/10 s countdown runs, then the capture is taken |
| Background tool | Editor side panel (⌥⌘I), previewed live on the canvas: gradient presets or your own two colors and angle, solid color, an image (file, clipboard, drag & drop, recents), the desktop wallpaper, a blurred copy of the screenshot, or transparent; padding, corners, shadow strength, 1:1 / 4:3 / 3:2 / 16:9 / 4:5 / 9:16 ratio; toggle with ⌥⌘B, optionally kept on for new images |
| Annotation editor | Arrow, line, rectangle, filled rectangle, ellipse, pen, highlighter, text, numbered counters, blur, pixelate, crop, select/move/delete, color swatches + picker, stroke width, undo/redo, copy, save, save as, pin, drag out |
| Recording | Area / window / full display to MP4 (H.264, 30/60 fps, mic, system audio, cursor, click highlights) or GIF; floating timer with Stop / Discard; menu-bar icon turns into a stop button; optional webcam bubble and keystroke display (area / full-display recordings) |
| Video trimming | Trim any MP4/MOV (from Quick Access or Open Video to Trim…); saves "(Trimmed)" next to the original |
| Scrolling capture | Select a region and scroll down and/or up (or Auto-scroll). 30 fps SCStream, tolerant row-profile matching, sticky header/footer detection, content above the start inserted under the header, recovery after scrolling too fast, live preview strip |
| OCR | Select an area, recognized text goes to the clipboard (Vision, automatic language) |
| Pin | Always-on-top screenshot: drag, scroll/pinch to resize, right-click for opacity, copy, save, annotate |
| Desktop icons | Hides icons by covering them with the wallpaper (Finder untouched); captures include the cover |
| Smart file names | Template with {app} {window} {type} {date} {time}, e.g. "Safari – GitHub 2026-11-11 at 10.22.01.png"; empty parts and their dashes are dropped |
| Folders & cleanup | Save into one folder or per day / month / app; move OpenShot captures older than 1/7/30/90 days to the Trash (only files OpenShot tagged); Tidy Desktop moves macOS and OpenShot screenshots into Pictures › Screenshots by month |
| Auto-redact | Editor Redact button (⇧⌘R) or automatic after capture: on-device OCR finds emails, phone numbers, card numbers (Luhn-checked), IBANs (checksum), IP addresses, API keys / tokens / passwords and long random strings, then pixelates, blurs or black-boxes them |
| Export size | Save at full resolution, standard 1×, 75% or 50%, with an optional max width; optionally applied to copy/drag; per-file size menu in Save As; DPI adjusted to keep point size |
| History | Last 100 captures in `~/Library/Application Support/OpenShot/History`, grid browser with open, copy, pin, reveal, delete |
| Settings | Save folder, PNG/JPEG, default after-capture action (save / copy / both / open in editor, also in the menu bar), Quick Access / also open the editor after capture, overlay position/size, self-timer length, freeze screen, shadow, cursor, sound, recording and GIF options, keystrokes, webcam, launch at login, remapping of every global shortcut and of the in-overlay keys |

## Shortcuts

| Action | Default |
|---|---|
| All-in-One | ⌥⇧0 |
| Capture Area | ⌥⇧1 |
| Capture Window | ⌥⇧2 |
| Capture Fullscreen | ⌥⇧3 |
| Scrolling Capture | ⌥⇧4 |
| Record Screen / Stop | ⌥⇧5 |
| Capture Text (OCR) | ⌥⇧6 |
| Capture Previous Area | ⌥⇧7 |
| Self-Timer Capture | ⌥⇧8 |
| Detect & Capture | ⌥⇧9 |
| Record GIF / Toggle Auto-Padding / Restore Recently Closed | none (assign in Settings) |

While selecting (remappable): `Space` toggles area/window mode, `F` takes the whole display, `B` toggles auto-padding. Fixed: `1–9` mode (All-in-One), `↑↓`/scroll (Detect size, or auto-pad margin while dragging), `⌥`-scroll / `⌥↑↓` / `−` `+` (auto-pad margin), `Delete` (automatic margin), `Esc` cancels.
In the editor: `V A L R F O P H T N B X C` switch tools, `⇧⌘R` redacts sensitive text, `⇧⌘B` balances padding, `Delete` removes the selection, `Return` applies a crop,
`⌘Z / ⇧⌘Z` undo/redo, `⌘S` save, `⇧⌘S` save as, `⇧⌘C` copy.

Remap any shortcut in Settings → Shortcuts (click it, press the new keys).

## Build

Requirements: macOS 15 and the Xcode Command Line Tools (Swift 6) or Xcode 16+.

```bash
./build.sh                  # build/OpenShot.app for this Mac
./scripts/make-icon.sh      # regenerate Resources/AppIcon.icns from Resources/Icon/AppIcon.svg
./release.sh                # universal app + dist/OpenShot-<version>.dmg (copied to site/downloads)
```

### Shipping a release

Other Macs only open apps signed with a **Developer ID Application** certificate and notarized by Apple
(needs a paid Apple Developer account):

```bash
xcrun notarytool store-credentials openshot-notary --apple-id you@example.com --team-id TEAMID   # once
SIGN_ID="Developer ID Application: Your Name (TEAMID)" NOTARY_PROFILE=openshot-notary ./release.sh
```

The script signs with the hardened runtime and `Resources/OpenShot.entitlements` (camera, microphone),
builds the DMG (styled drag-to-Applications window: art from `scripts/dmg-background.swift`, layout set through Finder, which asks once for Automation permission), submits it, waits, and staples the ticket. Bump `CFBundleShortVersionString` /
`CFBundleVersion` in `Resources/Info.plist` for each release.

### Website (Vercel)

The site in `site/` is deployed by Vercel's GitHub integration (project `openshot`, root directory `site`,
no build step). Every push to `main` deploys to production; pushes to other branches and pull requests get
preview URLs. After `./release.sh`, commit the new DMG in `site/downloads` (and update the version in the
links in `site/index.html` and `site/vercel.json`), then push. Manual deploy from the repo root:
`npx vercel deploy --prod`.

### Signing and permissions

On first capture macOS asks for **Screen Recording** permission (System Settings → Privacy & Security → Screen & System Audio Recording).
Turn on OpenShot there, then quit and reopen the app.

An ad-hoc signature changes on every rebuild, so macOS will ask for the permission again each time.
`build.sh` uses a self-signed code-signing certificate named "OpenShot Dev" (or "FrameGrab Dev") when
one exists in your keychain; otherwise pass any stable identity:

```bash
security find-identity -v -p codesigning       # copy the identity name
SIGN_ID="Apple Development: Your Name (TEAMID)" ./build.sh
```

Other permissions, requested only when used:

- **Microphone**: when "Record microphone" is on.
- **Accessibility**: for the Auto-scroll toggle in scrolling capture and for showing keystrokes in recordings.
- **Camera**: when "Show webcam overlay" is on.

Install permanently with `cp -R build/OpenShot.app /Applications/` (Launch at login works best from /Applications).

## Project layout

```
Sources/OpenShot/
  App.swift                  entry point, menu-bar item, main menu
  Shortcuts.swift            global shortcuts, overlay keys, default mode
  LegacyMigration.swift      imports FrameGrab settings and history once
  HotKeys.swift              Carbon global hotkeys
  Settings.swift             Prefs (UserDefaults) + Settings window
  CaptureCoordinator.swift   all capture flows
  Capture/
    ScreenCapture.swift      ScreenCaptureKit helpers, CaptureItem, coordinate conversion
    SelectionOverlay.swift   crosshair overlay, magnifier, window hover
    ScrollStitcher.swift     frame matching and stitching (pure, testable)
    ScrollingCapture.swift   region stream + scrolling session UI
    CapturePicker.swift      the All-in-One mode list
    RegionDetector.swift     Detect mode: region suggestions under the pointer
    OCR.swift                Vision text recognition
  Recording/
    ScreenRecorder.swift     SCStream + SCRecordingOutput
    RecordingSession.swift   recording flow, border, control panel
    GIFConverter.swift       MP4 -> GIF, poster frames
  Output/
    ImageOutput.swift        save, clipboard, sound, after-capture pipeline
    QuickAccess.swift        floating thumbnails
    PinWindow.swift          pinned screenshots
    Toast.swift              HUD messages
    History.swift            capture history store + window
  Editor/
    EditorModel.swift        tools, annotations, undo, crop, flatten
    AnnotationRenderer.swift drawing of every annotation type
    CanvasView.swift         interactive canvas
    EditorWindow.swift       toolbar + window
    EditorInspector.swift    side panel: margins + background
    Backdrop.swift           background fills, layout and rendering
  Extras/
    DesktopIconsHider.swift  wallpaper cover windows
```

## Known limitations

- Scrolling capture: content that animates by itself can't be matched.
- Detect works from pixels; very low-contrast cards (no border, same color as the page) aren't found as boxes.
- "OpenShot" is also the name of an open-source video editor (openshot.org); check the name before publishing.
- Hidden desktop icons with dynamic wallpapers show the wallpaper as it looked when you toggled the option.
- No cloud upload or share links.
- Webcam and keystroke overlays are not shown in single-window recordings (those capture only the window).
- Building with only the Command Line Tools (no Xcode) needs `@State` written out by hand; see the comments in the SwiftUI views.
