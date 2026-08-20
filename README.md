<p align="center">
  <img src="docs/images/icon.png" width="128" alt="Grabby icon">
</p>

<h1 align="center">Grabby</h1>

<p align="center">
  A tiny, fast, native screenshot utility that lives in your Mac's menu bar.<br>
  Full screen · any window · any area — to a file or straight to the clipboard.
</p>

<p align="center">
  <a href="https://github.com/ericwilhite/grabby/releases/latest"><b>⬇ Download the latest release</b></a>
  &nbsp;·&nbsp; macOS 13 Ventura or later &nbsp;·&nbsp; Apple Silicon + Intel &nbsp;·&nbsp; MIT licensed
</p>

---

## Why Grabby

- **Three captures, zero fuss** — full screen, click-to-pick a window, or drag a selection.
- **Sensible files** — sortable names like `2026-08-20_08-11-32.png` in `~/Screenshots` (or any folder you choose; Grabby remembers).
- **Or skip the file** — flip one switch and every capture goes to the clipboard instead.
- **Fast hotkeys** — `⌥1` full screen, `⌥2` window, `⌥3` selection out of the box; change them to anything, including bare function keys for a single-press capture.
- **Know it worked** — a small confirmation panel shows a thumbnail with **Show in Finder / Open**, or **Open / Save to Folder** for clipboard captures.
- **Native and tiny** — Swift + AppKit, no Dock icon, no Electron, no dependencies, well under a megabyte. Uses macOS's own capture engine, so you get the system crosshair, window highlighting and Retina handling for free.
- **Starts with your Mac** — registers as a login item on first launch (turn it off any time from the menu).

## Install

1. **[Download `Grabby-x.y.z.zip`](https://github.com/ericwilhite/grabby/releases/latest)**, unzip it, and drag **Grabby.app** into your **Applications** folder.
2. Open Grabby. Because it isn't notarized by Apple (yet), the first launch needs a one-time OK:
   - **macOS 15 and later:** the first attempt is blocked — go to **System Settings → Privacy & Security**, scroll down and click **Open Anyway**, then open Grabby again.
   - **macOS 13–14:** right-click (Control-click) Grabby.app → **Open** → **Open**.
   - Terminal alternative: `xattr -dr com.apple.quarantine /Applications/Grabby.app`
3. Take your first capture. macOS asks for **Screen Recording** permission — enable Grabby in System Settings → Privacy & Security → Screen Recording, then **quit Grabby from its menu and open it again** (macOS only applies the grant after a restart).

That's it. Grabby lives in the menu bar (camera icon) and starts automatically at login.

> Prefer building it yourself? See [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md) — `make app` is all it takes, no Xcode.app required.

## Using Grabby

| Action | Default hotkey | What happens |
|---|---|---|
| Capture Full Screen | `⌥1` | Grabs every display immediately |
| Capture Window | `⌥2` | Cursor becomes a camera; hover highlights a window, click to capture, Esc to cancel |
| Capture Selection | `⌥3` | Drag a rectangle (press Space to switch to window-pick), Esc to cancel |

**Menu bar (camera icon):**
- **Save to File / Copy to Clipboard** — where captures go.
- **Folder: ~/Screenshots** → Choose Folder…, Open in Finder, Reveal Last.
- **Confirmation Panel** — Off / 3 s / 6 s / 10 s / Until dismissed.
- **Launch at Login** — toggle.
- **Settings…** — hotkeys (click a field, press a shortcut; Delete clears; F-keys work without modifiers), filename prefix, window-capture behavior, shutter sound, click-the-icon-to-capture, and more.

**Tip:** in Settings, turn on *"Left-click the menu bar icon to capture a selection"* — then one click starts a selection capture; right-click opens the menu.

## FAQ

**"Apple could not verify Grabby is free of malware."** Grabby is open source but not (yet) signed with a paid Apple Developer ID, so Gatekeeper can't vouch for it. Follow step 2 under *Install*; you only need to do it once per version. You can also build it from source in a minute.

**It asks for Screen Recording permission and then captures only my wallpaper.** Enable Grabby under System Settings → Privacy & Security → Screen Recording and then quit and reopen Grabby. If it keeps asking after an update, remove the old Grabby row there (➖) and grant it again.

**Can I change the hotkeys?** Yes — Settings… → click a shortcut field and press the new combination. Function keys (F1–F19) are accepted with no modifier at all.

**Where's the annotation editor / scrolling capture / cloud upload?** Not here, on purpose. Grabby does one thing quickly. For those, look at CleanShot X or Shottr.

## Documentation

- [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md) — building from source, code layout, signing, cutting a release
- [docs/PLAN.md](docs/PLAN.md) — design notes and decisions
- [Releases](https://github.com/ericwilhite/grabby/releases) — downloads and changelog
- [Issues](https://github.com/ericwilhite/grabby/issues) — bugs and ideas welcome

## License

[MIT](LICENSE) — © 2026 Eric Wilhite
