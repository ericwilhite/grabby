import AppKit
import ServiceManagement

final class SettingsWindowController: NSWindowController, NSTextFieldDelegate, NSWindowDelegate {
    private let settings: Settings
    private let hotkeys: HotkeyManager
    private var recorders: [CaptureMode: HotkeyRecorderView] = [:]
    private var launchAtLoginButton: NSButton!
    private var confirmPopup: NSPopUpButton!

    init(settings: Settings, hotkeys: HotkeyManager) {
        self.settings = settings
        self.hotkeys = hotkeys
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 440, height: 400),
                              styleMask: [.titled, .closable], backing: .buffered, defer: false)
        window.title = "Grabby Settings"
        window.isReleasedWhenClosed = false
        super.init(window: window)
        window.delegate = self
        buildUI()
        window.center()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func show() {
        refresh()
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    // MARK: UI

    private func buildUI() {
        guard let content = window?.contentView else { return }
        var rows: [[NSView]] = []

        rows.append([sectionLabel("Shortcuts"), NSGridCell.emptyContentView])
        for mode in CaptureMode.allCases {
            let recorder = HotkeyRecorderView()
            recorder.onChange = { [weak self] hotkey in self?.settings.setHotkey(hotkey, for: mode) }
            recorder.onRecordingChanged = { [weak self] recording in
                guard let self else { return }
                // Pause global hotkeys while recording so the keypress reaches the recorder.
                if recording { self.hotkeys.unregisterAll() } else { self.hotkeys.apply(self.settings) }
            }
            recorders[mode] = recorder
            rows.append([label(mode.shortTitle), recorder])
        }
        rows.append([NSGridCell.emptyContentView,
                     hint("Click a field, then press a shortcut. Delete clears it.\nFunction keys (F1–F19) work without modifiers.")])

        rows.append([sectionLabel("Files"), NSGridCell.emptyContentView])
        let prefixField = NSTextField(string: settings.filenamePrefix)
        prefixField.placeholderString = "optional, e.g. shot_"
        prefixField.delegate = self
        prefixField.widthAnchor.constraint(equalToConstant: 180).isActive = true
        rows.append([label("Filename prefix"), prefixField])
        rows.append([NSGridCell.emptyContentView, hint("Files are named like 2026-08-20_08-11-32.png")])

        rows.append([sectionLabel("Behavior"), NSGridCell.emptyContentView])
        rows.append([NSGridCell.emptyContentView, checkbox("Left-click the menu bar icon to capture a selection (right-click for menu)", \.clickIconCaptures)])
        rows.append([NSGridCell.emptyContentView, checkbox("Window capture grabs the frontmost window automatically (instead of click-to-pick)", \.captureFrontmostWindowAutomatically)])
        rows.append([NSGridCell.emptyContentView, checkbox("Include window shadow in window captures", \.includeWindowShadow)])
        rows.append([NSGridCell.emptyContentView, checkbox("Play shutter sound", \.playSound)])
        let confirmPopup = NSPopUpButton(frame: .zero, pullsDown: false)
        confirmPopup.addItems(withTitles: Settings.confirmationChoices.map { $0.title })
        confirmPopup.target = self
        confirmPopup.action = #selector(confirmationChanged(_:))
        self.confirmPopup = confirmPopup
        rows.append([label("Confirmation panel"), confirmPopup])
        launchAtLoginButton = NSButton(checkboxWithTitle: "Launch Grabby at login", target: self, action: #selector(toggleLaunchAtLogin(_:)))
        rows.append([NSGridCell.emptyContentView, launchAtLoginButton])

        let grid = NSGridView(views: rows)
        grid.translatesAutoresizingMaskIntoConstraints = false
        grid.rowSpacing = 8
        grid.columnSpacing = 12
        grid.column(at: 0).xPlacement = .trailing
        grid.rowAlignment = .firstBaseline
        for (i, row) in rows.enumerated() where row.first is SectionLabel {
            grid.row(at: i).topPadding = i == 0 ? 0 : 14
        }

        content.addSubview(grid)
        NSLayoutConstraint.activate([
            grid.topAnchor.constraint(equalTo: content.topAnchor, constant: 20),
            grid.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 20),
            grid.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -20),
            grid.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -20),
        ])
        content.layoutSubtreeIfNeeded()
        window?.setContentSize(content.fittingSize)
    }

    private func refresh() {
        for (mode, recorder) in recorders { recorder.hotkey = settings.hotkey(for: mode) }
        let idx = Settings.confirmationChoices.firstIndex { choice in
            if let s = choice.seconds { return settings.showConfirmation && settings.confirmationDuration == s }
            return !settings.showConfirmation
        } ?? 2
        confirmPopup.selectItem(at: idx)
        let bundled = Bundle.main.bundleIdentifier != nil
        launchAtLoginButton.isEnabled = bundled
        launchAtLoginButton.state = bundled && SMAppService.mainApp.status == .enabled ? .on : .off
    }

    private final class SectionLabel: NSTextField {}

    private func sectionLabel(_ text: String) -> NSView {
        let l = SectionLabel(labelWithString: text)
        l.font = NSFont.boldSystemFont(ofSize: NSFont.systemFontSize)
        return l
    }

    private func label(_ text: String) -> NSView {
        NSTextField(labelWithString: text)
    }

    private func hint(_ text: String) -> NSView {
        let l = NSTextField(wrappingLabelWithString: text)
        l.font = NSFont.systemFont(ofSize: NSFont.smallSystemFontSize)
        l.textColor = .secondaryLabelColor
        l.preferredMaxLayoutWidth = 300
        return l
    }

    private var checkboxBindings: [NSButton: ReferenceWritableKeyPath<Settings, Bool>] = [:]

    private func checkbox(_ title: String, _ keyPath: ReferenceWritableKeyPath<Settings, Bool>) -> NSButton {
        let b = NSButton(checkboxWithTitle: title, target: self, action: #selector(checkboxChanged(_:)))
        b.state = settings[keyPath: keyPath] ? .on : .off
        checkboxBindings[b] = keyPath
        return b
    }

    // MARK: Actions

    @objc private func checkboxChanged(_ sender: NSButton) {
        guard let keyPath = checkboxBindings[sender] else { return }
        settings[keyPath: keyPath] = sender.state == .on
    }

    @objc private func confirmationChanged(_ sender: NSPopUpButton) {
        let choice = Settings.confirmationChoices[sender.indexOfSelectedItem]
        if let seconds = choice.seconds {
            settings.confirmationDuration = seconds
            settings.showConfirmation = true
        } else {
            settings.showConfirmation = false
        }
    }

    @objc private func toggleLaunchAtLogin(_ sender: NSButton) {
        do {
            if sender.state == .on {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            sender.state = sender.state == .on ? .off : .on
            let alert = NSAlert(error: error)
            alert.messageText = "Couldn't change login item"
            alert.runModal()
        }
    }

    // Stop any in-progress shortcut recording (re-enabling global hotkeys) when the window closes or loses focus.
    func windowWillClose(_ notification: Notification) { window?.makeFirstResponder(nil) }
    func windowDidResignKey(_ notification: Notification) { window?.makeFirstResponder(nil) }

    func controlTextDidChange(_ notification: Notification) {
        guard let field = notification.object as? NSTextField else { return }
        settings.filenamePrefix = field.stringValue
    }
}
