import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let settings = Settings.shared
    private var capturer: Capturer!
    private var hotkeys: HotkeyManager!
    private var statusMenu: StatusMenu!
    private var settingsWindow: SettingsWindowController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        settings.ensureSaveDirectoryExists()
        LoginItem.registerOnFirstLaunchIfAppropriate()
        capturer = Capturer(settings: settings)

        hotkeys = HotkeyManager()
        hotkeys.onTrigger = { [weak self] mode in self?.capturer.capture(mode) }
        hotkeys.apply(settings)

        statusMenu = StatusMenu(settings: settings, capturer: capturer) { [weak self] in
            self?.showSettings()
        }

        NotificationCenter.default.addObserver(forName: Settings.changed, object: nil, queue: .main) { [weak self] _ in
            guard let self else { return }
            self.hotkeys.apply(self.settings)
            self.statusMenu.configureClickBehavior()
        }

        // Hidden: `Grabby --demo-hud` shows the confirmation panel with a placeholder image (for UI testing).
        if CommandLine.arguments.contains("--demo-hud") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                let sample = NSImage(named: NSImage.applicationIconName)
                CaptureHUD.shared.show(.file(Settings.shared.saveDirectory.appendingPathComponent("2026-08-20_08-11-32.png"), sample))
                if let i = CommandLine.arguments.firstIndex(of: "--demo-hud-out"), i + 1 < CommandLine.arguments.count {
                    let out = URL(fileURLWithPath: CommandLine.arguments[i + 1])
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
                        CaptureHUD.shared.snapshot(to: out)
                        CaptureHUD.shared.show(.clipboard(sample))
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
                            CaptureHUD.shared.snapshot(to: out.deletingPathExtension().appendingPathExtension("clipboard.png"))
                            NSApp.terminate(nil)
                        }
                    }
                }
            }
        }
    }

    private func showSettings() {
        if settingsWindow == nil {
            settingsWindow = SettingsWindowController(settings: settings, hotkeys: hotkeys)
        }
        settingsWindow?.show()
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
