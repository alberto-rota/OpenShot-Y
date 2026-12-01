<p align="center">
  <img src="site/icon-512.png" width="112" alt="OpenShot-Y icon: a camera aperture">
</p>

<h1 align="center">OpenShot-Y</h1>

<p align="center">
  Screenshots and screen recordings from the macOS menu bar.<br>
  Free, no account, nothing leaves your Mac.
</p>

<p align="center">
  <a href="https://albertorota.dev/openshot/download"><b>Download for macOS</b></a> ·
  <a href="https://albertorota.dev/openshot">Website</a> ·
  <a href="https://albertorota.dev/openshot/docs.html">Manual</a>
</p>

<p align="center">
  <img src="site/media/capture.gif" width="800" alt="Selecting a card on a dashboard with OpenShot-Y. An even margin appears around the selection while dragging, and the finished screenshot slides into the corner of the screen.">
</p>

macOS already takes a decent screenshot. What it doesn't do is everything that happens next: cropping
the image again because the button is jammed against the edge, renaming `Screenshot 2026-11-18 at
14.02.07.png`, or covering up an email address before you paste it into a bug report. OpenShot-Y takes
care of those while you capture.

## What it does

### Even margins, as you select

Drag over something and OpenShot-Y shows the margin it will add, the same on all four sides, so nothing
ends up jammed against the edge. Scroll while dragging to make it bigger or smaller, or turn it off in
the menu.

### Point at it instead of dragging

<img src="site/media/detect.gif" width="800" alt="Detect mode: pointing at an email address outlines its paragraph, scrolling grows the outline to the section and then the whole card, and a click captures it.">

Press <kbd>⌥⇧9</kbd> and move the pointer around. OpenShot-Y outlines the word, button, card or panel
underneath it. Scroll to step up to the next size, click to take it.

### Edit, redact and dress it up

<img src="site/media/editor.gif" width="800" alt="The OpenShot-Y editor: pressing Redact covers an email address, a phone number and an API key, the screenshot gets a gradient background with rounded corners, and an arrow is drawn.">

Double-click the preview to open the editor: arrows, boxes, text, numbered steps, highlighter, blur
and crop. **Redact** (<kbd>⇧⌘R</kbd>) finds email addresses, phone and card numbers, IBANs and API
keys and covers them. **Background** puts the shot on a gradient, a colour or your wallpaper, with
rounded corners and a shadow. Put it in a macOS-style window with a title you choose, add a frosted glass
frame, and use **Spotlight**, the **magnifier** and **callouts** to point at what matters.

### Whole pages in one image

<img src="site/media/scrolling.gif" width="800" alt="Scrolling capture: a long table is scrolled while a preview strip on the side grows into one tall screenshot.">

Scrolling capture stitches the page together while you scroll and keeps a sticky header once instead
of repeating it on every screen.

### And the rest

- **Screen recording** to MP4 or GIF, with clicks, keystrokes and a webcam bubble if you want them,
  and a trimmer for cutting the ends.
- **Copy text** from anything on screen, even images and videos.
- **Useful file names** like `Safari – Pull requests 2026-11-18 at 14.02.07.png`, sorted into folders
  by day, month or app if you like.
- **Pin** a screenshot so it floats above your other windows while you work.
- **History** of your last 100 captures.
- **Hide desktop icons** for clean full-screen shots.
- **On-the-fly mode**: turn on *On-the-fly mode* and the app quits after every capture; your shortcuts keep working through a tiny background helper.

## Install

1. Download [OpenShot-Y-0.1.2.dmg](https://albertorota.dev/openshot/download), open it and drag
   OpenShot-Y into Applications.
2. Open it. This version isn't notarized by Apple yet, so the first time macOS will refuse. Go to
   **System Settings › Privacy & Security** and click **Open Anyway**. If that button isn't there, or
   macOS says the app is damaged, run this once in Terminal and open it again:
   ```bash
   xattr -dr com.apple.quarantine /Applications/OpenShot-Y.app
   ```
3. Allow **Screen Recording** when asked, then quit and reopen OpenShot-Y.

The aperture icon appears in the menu bar. There's no Dock icon and no main window; everything is in
that menu.

Needs macOS 15 Sequoia or later. Runs on Apple silicon and Intel.

## Shortcuts

| Shortcut | What it does |
|---|---|
| <kbd>⌥⇧0</kbd> | All-in-One: every mode from one crosshair |
| <kbd>⌥⇧1</kbd> | Capture an area |
| <kbd>⌥⇧2</kbd> | Capture a window |
| <kbd>⌥⇧3</kbd> | Capture the whole screen |
| <kbd>⌥⇧4</kbd> | Scrolling capture |
| <kbd>⌥⇧5</kbd> | Start or stop a recording |
| <kbd>⌥⇧6</kbd> | Copy the text in an area |
| <kbd>⌥⇧9</kbd> | Detect: point at something to capture it |

Change any of them in **Settings › Shortcuts**. The [manual](https://albertorota.dev/openshot/docs.html)
lists the keys that work while you're selecting and in the editor.

## Privacy

OpenShot-Y makes no network connections and has no account or analytics. Text recognition, for
redaction and for copying text, runs on your Mac with Apple's Vision framework.

It only asks for a permission the first time a feature needs it: Screen Recording for any capture,
Microphone if you record your voice, Camera for the webcam bubble, and Accessibility for auto-scroll
and showing keystrokes.

## Known limitations

- Scrolling capture can't match content that moves on its own, like animations or videos.
- Detect works from pixels, so a card with no border and the same colour as the page isn't picked up
  as a box.
- Webcam and keystroke overlays don't appear in single-window recordings.
- With a dynamic wallpaper, hidden desktop icons show the wallpaper as it was when you hid them.
- No cloud upload or share links.

## Building from source

```bash
./build.sh
open build/OpenShot-Y.app
```

You need macOS 15 and Xcode 16 or the Command Line Tools. Releasing, signing, the website and the
project layout are covered in [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md).
