# Grabby — lightweight native macOS screenshot utility

## Goals
- Tiny menubar app (no Dock icon), Swift + AppKit, zero dependencies
- Capture: full screen / frontmost window / selectable rectangle
- Output: timestamped PNG in a chosen folder (default `~/Screenshots`) **or** clipboard
- Remember folder + destination choice
- Configurable global hotkeys; reaching the selection tool must be as few presses as possible
- Open source (MIT), builds with Command Line Tools only (no Xcode.app required)

## Decisions made
- **Capture engine: `/usr/sbin/screencapture`** (Apple's binary), driven via `Process`
  - `-i` native crosshair selector (Space → window picker), `-l <windowID>` frontmost window,
    `-c` clipboard, `-x` silent, `-t png`. Handles Retina/multi-display/shadows.
  - ScreenCaptureKit + custom overlay stays the v2 upgrade path if a bespoke selector is ever wanted.
- **Filenames: sortable** `yyyy-MM-dd_HH-mm-ss.png` → `2026-08-20_08-11-32.png`
  - Collision in same second → `2026-08-20_08-11-32_2.png` (sorts after the original)
  - Optional prefix setting (e.g. `shot_`), default empty
- **Hotkeys: fully configurable**, Carbon `RegisterEventHotKey` (no Accessibility permission)
- **Hotkeys: minimal presses to the selector**
  - Proposed defaults: `⌥1` full screen, `⌥2` window, `⌥3` selection (2 keys, mirrors system numbers;
    ⌥-digit is almost never globally bound elsewhere)
  - Recorder accepts **modifier-less function keys** (F1–F19) → single-press capture if you have a spare F-key
  - Setting: "Left-click menubar icon = capture selection" (right-click / ⌥-click opens the menu) → one click
  - The drag itself is unavoidable with `-i`; everything before it is one chord or one click

Rejected: SwiftUI `MenuBarExtra` (less control), Electron/Tauri (not native), `NSEvent` global monitors
(need Accessibility), third-party KeyboardShortcuts package (fine lib, but zero-deps is the goal; a
recorder view is ~100 lines).

## Architecture (SwiftPM executable, ~600–800 lines)
```
screenshot/
  Package.swift                 # macOS 13+, single executable target
  Sources/Grabby/
    main.swift                  # NSApplication + AppDelegate, LSUIElement agent
    StatusMenu.swift            # NSStatusItem + NSMenu; left/right-click behaviour
    Capture.swift               # CaptureMode {full, window, selection} → screencapture args, run, result
    FrontWindow.swift           # frontmost app PID → topmost layer-0 on-screen window ID
    Hotkeys.swift               # Carbon hotkey registration/unregistration, keyCode+mods model
    HotkeyRecorderView.swift    # NSView that records a chord; displays ⌃⌥⇧⌘ symbols
    SettingsWindow.swift        # small NSWindow: 3 recorders, folder, prefix, click-to-capture, login item
    Settings.swift              # UserDefaults-backed model, change notifications
    Filename.swift              # sortable timestamp + collision suffix
  Resources/Info.plist          # CFBundleIdentifier, LSUIElement=YES, NSScreenCaptureUsageDescription
  scripts/bundle.sh             # swift build -c release → .app, codesign
  Makefile                      # make build / run / app / clean
  README.md  LICENSE (MIT)
```

### Menu
```
Capture Full Screen        ⌥1
Capture Frontmost Window   ⌥2
Capture Selection…         ⌥3
──────────────
Save to: ◉ File  ○ Clipboard
Folder: ~/Screenshots  ▸ Choose…  / Reveal in Finder
──────────────
Settings…  (hotkeys, prefix, click-to-capture, launch at login)
Quit
```
Nice-to-have: hold ⌥ on a capture item to invert destination for that one shot.

### Capture flow
1. Hotkey / menu / icon-click → `CaptureMode`
2. Window mode: native click-to-pick (`-w`, hover highlights the window). Optional setting grabs the
   frontmost window automatically via `-l <id>` (CGWindowList lookup, no extra permission)
3. Args: `screencapture -x -t png [-i | -l <id>] [-c | <path>]`
4. Run async; on success show a floating confirmation panel bottom-right (thumbnail + Show in Finder /
   Open, or Open / Save to Folder for clipboard); non-zero exit / no file = user cancelled, stay silent
5. Ensure save folder exists on launch and before each save

### Settings (UserDefaults; non-sandboxed so plain paths are fine)
- `saveDirectory` (default `~/Screenshots`), `destination: file|clipboard`, `filenamePrefix`
- `hotkey.selection / .full / .window` → `{keyCode, modifiers}` (modifiers may be 0 for F-keys)
- `clickIconCaptures: Bool`, `launchAtLogin` via `SMAppService.mainApp`

### Build / signing / distribution
- `swift build -c release` → `scripts/bundle.sh` assembles `Grabby.app`
- Sign with a **stable self-signed "Code Signing" cert**, not ad-hoc — TCC keys the Screen Recording
  grant on bundle ID + signature, ad-hoc re-prompts after every rebuild
- Releases: zipped `.app` on GitHub (unnotarized → right-click → Open; document). Homebrew cask later.

## Milestones
1. **Skeleton** — menubar agent app, builds, bundles to `.app`, menu, quit
2. **Capture to file** — three modes, sortable timestamped PNG to `~/Screenshots`, TCC prompt
3. **Destination + folder** — clipboard toggle, folder chooser, persistence, reveal
4. **Hotkeys** — Carbon hotkeys with defaults, recorder view, settings window, icon click-to-capture
5. **Polish / ship** — launch at login, notification, README, LICENSE, release script

## Open
- (name: Grabby ✓)
- Window shadow in window captures (`-o` drops it) — default keep, toggle in settings
