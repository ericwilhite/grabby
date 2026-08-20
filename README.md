# Grabby

A tiny, native macOS menu bar screenshot utility. Swift + AppKit, zero dependencies,
no Dock icon.

- **Full screen**, **window** (hover to highlight, click to pick), or **selection** capture
- Save as a sortable timestamped PNG (`2026-08-20_08-11-32.png`) to `~/Screenshots`
  (or any folder you pick — it's remembered), or **copy to the clipboard**
- Configurable global hotkeys — defaults `⌥1` full screen, `⌥2` window, `⌥3` selection.
  Function keys work with no modifier at all for a single-press selector.
- Optional: left-click the menu bar icon to start a selection capture immediately
- Confirmation panel after every capture with a thumbnail and quick actions (duration
  configurable from the menu: 3/6/10 s, until dismissed, or off)
  (**Show in Finder** / **Open**, or **Open** / **Save to Folder** for clipboard captures)
- Launch at login

Capture is done by driving Apple's own `/usr/sbin/screencapture`, so you get the
native crosshair/window picker, Retina and multi-display handling, for ~free.

## Build

Requires macOS 13+ and the Xcode Command Line Tools (no Xcode.app needed).

```sh
make app        # → build/Grabby.app
make run        # build + open
make install    # copy to /Applications
```

The first capture triggers macOS's **Screen Recording** permission prompt
(System Settings → Privacy & Security → Screen Recording). Without it, captures
contain only the desktop wallpaper.

### Stable code signing (recommended for development)

`bundle.sh` signs ad-hoc by default. macOS ties the Screen Recording grant to the
app's signature, so an ad-hoc build re-prompts after every rebuild. To avoid that,
create a self-signed certificate once and build with it:

```sh
make cert      # one-time: creates + trusts a "Grabby Dev" identity in your login keychain (asks for your password)
make app       # bundle.sh picks it up automatically from now on
```

## Usage

Click the camera icon in the menu bar, or use the hotkeys. Open **Settings…** to
change shortcuts, filename prefix, sound, notifications, and click behavior.

## License

MIT
