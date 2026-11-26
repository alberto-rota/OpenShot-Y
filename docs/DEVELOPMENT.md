# Developing OpenShot

OpenShot is plain Swift (Swift 5 language mode) on AppKit, SwiftUI and ScreenCaptureKit. It has no
third-party dependencies and makes no network connections.

## Build

You need macOS 15 and either Xcode 16+ or the Xcode Command Line Tools (Swift 6).

```bash
./build.sh                  # build/OpenShot-Y.app for this Mac
./scripts/make-icon.sh      # regenerate Resources/AppIcon.icns from Resources/Icon/AppIcon.svg
./release.sh                # universal app + dist/OpenShot-Y-<version>.dmg (copied to site/downloads)
```

Install your build with `cp -R build/OpenShot-Y.app /Applications/`. Launch at login works best from
/Applications.

Building with only the Command Line Tools (no Xcode) needs `@State` written out by hand; see the
comments in the SwiftUI views.

### Keeping the Screen Recording permission between builds

An ad-hoc signature changes on every rebuild, so macOS asks for Screen Recording again each time.
`build.sh` signs with a self-signed code-signing certificate named "OpenShot Dev" (or the older
"FrameGrab Dev") when one is in your keychain. Otherwise pass any identity that stays the same:

```bash
security find-identity -v -p codesigning
SIGN_ID="Apple Development: Your Name (TEAMID)" ./build.sh
```

## Releasing

Other Macs only open apps signed with a **Developer ID Application** certificate and notarized by
Apple, which needs a paid Apple Developer account.

```bash
xcrun notarytool store-credentials openshot-notary --apple-id you@example.com --team-id TEAMID   # once
SIGN_ID="Developer ID Application: Your Name (TEAMID)" NOTARY_PROFILE=openshot-notary ./release.sh
```

`release.sh` signs with the hardened runtime and `Resources/OpenShot.entitlements` (camera,
microphone), builds the DMG with its drag-to-Applications window (art from
`scripts/dmg-background.swift`; Finder lays out the window and asks once for Automation permission),
submits it for notarization, waits, and staples the ticket.

Before each release, bump `CFBundleShortVersionString` and `CFBundleVersion` in `Resources/Info.plist`.

## Website

The site in `site/` is static HTML with no build step, published at
https://www.albertorota.dev/openshot. Every page links to its files with absolute `/openshot/...`
paths, so it works under that prefix.

- Vercel deploys it from GitHub (project `openshot`, root directory `site`). Every push to `main` goes
  to production at openshot-eight.vercel.app; other branches and pull requests get preview URLs.
  `site/vercel.json` maps `/openshot/...` back onto the files, so the site also answers on that
  domain under the same paths.
- The personal site (repo `albertorotadotdev2.0`) proxies `/openshot` and `/openshot/*` to
  `openshot-eight.vercel.app/openshot/...` with a rewrite in its `next.config.mjs`. Visitors stay on
  albertorota.dev.

After `./release.sh`, commit the new DMG in `site/downloads`, update the version in the links in
`site/index.html`, `site/docs.html` and `site/vercel.json`, and push.

Preview locally with `npm install` once, then `npm run dev`: it opens http://localhost:5173/openshot/.
Saving a `.css` file updates the page in place (the demos keep their state); saving `.html` or `.js`
reloads it. Vite is only the local dev server (`vite.config.js`, `package.json` at the repo root):
the site has no build step and Vercel still serves `site/` as is.
Without Node, `python3 scripts/serve-site.py` serves the same thing at http://localhost:8642/openshot/
and reloads the page on every save.
Deploy by hand from the repo root with `npx vercel deploy --prod`.

## Demo clips

The clips in `site/media/` are used by both the README (GIF) and the website (MP4 + poster).

1. Open `scripts/demo/stage.html` in Safari. It's a made-up billing dashboard with a fake email
   address and API key for the redaction demo.
2. Record the screen with `screencapture -v -k raw.mov` (or QuickTime) while you use OpenShot.
3. Run `scripts/make-demo-media.sh raw.mov <name> [w:h:x:y]`. It crops, drops the frames where
   nothing happens, and writes `site/media/<name>.mp4`, `.gif` and `.jpg`.

## Project layout

```
Sources/OpenShot/
  App.swift                  entry point, menu-bar item, main menu
  Shortcuts.swift            global shortcuts, overlay keys, default mode
  LegacyMigration.swift      imports FrameGrab settings and history once
  HotKeys.swift              Carbon global hotkeys
  Settings.swift             preferences (UserDefaults) and the Settings window
  CaptureCoordinator.swift   all capture flows
  SelfTest.swift             test entry points, only built with -DSELFTEST
  Capture/
    ScreenCapture.swift      ScreenCaptureKit helpers, CaptureItem, coordinate conversion
    SelectionOverlay.swift   crosshair overlay, magnifier, window hover
    ScrollStitcher.swift     frame matching and stitching (pure, testable)
    ScrollingCapture.swift   region stream and scrolling session UI
    CapturePicker.swift      the All-in-One mode bar
    RegionDetector.swift     Detect mode: region suggestions under the pointer
    OCR.swift                Vision text recognition
  Recording/
    ScreenRecorder.swift     SCStream + SCRecordingOutput
    RecordingSession.swift   recording flow, border, control panel
    GIFConverter.swift       MP4 to GIF, poster frames
  Output/
    ImageOutput.swift        save, clipboard, sound, after-capture pipeline
    QuickAccess.swift        floating thumbnails
    PinWindow.swift          pinned screenshots
    Toast.swift              HUD messages
    History.swift            capture history store and window
  Editor/
    EditorModel.swift        tools, annotations, undo, crop, flatten
    AnnotationRenderer.swift drawing of every annotation type
    CanvasView.swift         interactive canvas
    EditorWindow.swift       toolbar and window
    EditorInspector.swift    side panel: margins and background
    Backdrop.swift           background fills, layout and rendering
  Extras/
    ApertureGlyph.swift      the menu-bar icon
    DesktopIconsHider.swift  wallpaper cover windows
```
