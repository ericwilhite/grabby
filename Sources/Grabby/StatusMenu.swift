import AppKit

final class StatusMenu: NSObject, NSMenuDelegate {
    private let settings: Settings
    private let capturer: Capturer
    private let openSettings: () -> Void
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let menu = NSMenu()

    init(settings: Settings, capturer: Capturer, openSettings: @escaping () -> Void) {
        self.settings = settings
        self.capturer = capturer
        self.openSettings = openSettings
        super.init()
        menu.delegate = self
        if let button = statusItem.button {
            button.image = MenuBarIcon.make()
            button.toolTip = "Grabby"
        }
        configureClickBehavior()
    }

    /// Left-click either opens the menu or (if enabled) captures a selection; right/⌥/⌃-click always opens the menu.
    func configureClickBehavior() {
        guard let button = statusItem.button else { return }
        if settings.clickIconCaptures {
            statusItem.menu = nil
            button.target = self
            button.action = #selector(iconClicked)
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
            button.toolTip = "Click: capture selection · Right-click: menu"
        } else {
            button.target = nil
            button.action = nil
            statusItem.menu = menu
            button.toolTip = "Grabby"
        }
    }

    @objc private func iconClicked() {
        let event = NSApp.currentEvent
        let wantsMenu = event?.type == .rightMouseUp
            || event?.modifierFlags.contains(.option) == true
            || event?.modifierFlags.contains(.control) == true
        if wantsMenu {
            statusItem.menu = menu
            statusItem.button?.performClick(nil)
            statusItem.menu = nil
        } else {
            capturer.capture(.selection)
        }
    }

    // MARK: NSMenuDelegate

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        for mode in CaptureMode.allCases {
            let item = NSMenuItem(title: mode.title, action: #selector(captureAction(_:)), keyEquivalent: "")
            item.target = self
            item.tag = mode.rawValue
            if let hotkey = settings.hotkey(for: mode) {
                item.keyEquivalent = hotkey.menuKeyEquivalent
                item.keyEquivalentModifierMask = hotkey.cocoaModifiers
            }
            menu.addItem(item)
        }

        menu.addItem(.separator())

        let toFile = NSMenuItem(title: "Save to File", action: #selector(setDestinationFile), keyEquivalent: "")
        toFile.target = self
        toFile.state = settings.destination == .file ? .on : .off
        menu.addItem(toFile)

        let toClipboard = NSMenuItem(title: "Copy to Clipboard", action: #selector(setDestinationClipboard), keyEquivalent: "")
        toClipboard.target = self
        toClipboard.state = settings.destination == .clipboard ? .on : .off
        menu.addItem(toClipboard)

        menu.addItem(.separator())

        let folderPath = (settings.saveDirectory.path as NSString).abbreviatingWithTildeInPath
        let folderItem = NSMenuItem(title: "Folder: \(folderPath)", action: nil, keyEquivalent: "")
        let folderMenu = NSMenu()
        let choose = NSMenuItem(title: "Choose Folder…", action: #selector(chooseFolder), keyEquivalent: "")
        choose.target = self
        folderMenu.addItem(choose)
        let reveal = NSMenuItem(title: "Open in Finder", action: #selector(openFolder), keyEquivalent: "")
        reveal.target = self
        folderMenu.addItem(reveal)
        if let last = capturer.lastSavedURL {
            folderMenu.addItem(.separator())
            let lastItem = NSMenuItem(title: "Reveal Last: \(last.lastPathComponent)", action: #selector(revealLast), keyEquivalent: "")
            lastItem.target = self
            folderMenu.addItem(lastItem)
        }
        folderItem.submenu = folderMenu
        menu.addItem(folderItem)

        let confirmItem = NSMenuItem(title: "Confirmation Panel", action: nil, keyEquivalent: "")
        let confirmMenu = NSMenu()
        for (index, choice) in Settings.confirmationChoices.enumerated() {
            let item = NSMenuItem(title: choice.title, action: #selector(setConfirmation(_:)), keyEquivalent: "")
            item.target = self
            item.tag = index
            let selected: Bool
            if let seconds = choice.seconds {
                selected = settings.showConfirmation && settings.confirmationDuration == seconds
            } else {
                selected = !settings.showConfirmation
            }
            item.state = selected ? .on : .off
            confirmMenu.addItem(item)
        }
        confirmItem.submenu = confirmMenu
        menu.addItem(confirmItem)

        menu.addItem(.separator())

        if LoginItem.isAvailable {
            let login = NSMenuItem(title: "Launch at Login", action: #selector(toggleLaunchAtLogin(_:)), keyEquivalent: "")
            login.target = self
            login.state = LoginItem.isEnabled ? .on : .off
            if LoginItem.requiresApproval { login.title = "Launch at Login (approve in System Settings)" }
            menu.addItem(login)
        }

        let settingsItem = NSMenuItem(title: "Settings…", action: #selector(showSettings), keyEquivalent: ",")
        settingsItem.target = self
        menu.addItem(settingsItem)

        let quit = NSMenuItem(title: "Quit Grabby", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        menu.addItem(quit)
    }

    // MARK: Actions

    @objc private func captureAction(_ sender: NSMenuItem) {
        guard let mode = CaptureMode(rawValue: sender.tag) else { return }
        // Let the menu fully close before the capture UI / window lookup runs.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [capturer] in
            capturer.capture(mode)
        }
    }

    @objc private func setConfirmation(_ sender: NSMenuItem) {
        guard Settings.confirmationChoices.indices.contains(sender.tag) else { return }
        if let seconds = Settings.confirmationChoices[sender.tag].seconds {
            settings.confirmationDuration = seconds
            settings.showConfirmation = true
        } else {
            settings.showConfirmation = false
        }
    }

    @objc private func setDestinationFile() { settings.destination = .file }
    @objc private func setDestinationClipboard() { settings.destination = .clipboard }

    @objc private func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.allowsMultipleSelection = false
        panel.prompt = "Choose"
        panel.message = "Choose where Grabby saves screenshots"
        panel.directoryURL = settings.saveDirectory
        NSApp.activate(ignoringOtherApps: true)
        if panel.runModal() == .OK, let url = panel.url {
            settings.saveDirectory = url
            settings.ensureSaveDirectoryExists()
        }
    }

    @objc private func openFolder() {
        settings.ensureSaveDirectoryExists()
        NSWorkspace.shared.open(settings.saveDirectory)
    }

    @objc private func revealLast() {
        guard let url = capturer.lastSavedURL else { return }
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }

    @objc private func toggleLaunchAtLogin(_ sender: NSMenuItem) {
        do {
            try LoginItem.setEnabled(!LoginItem.isEnabled)
        } catch {
            NSApp.activate(ignoringOtherApps: true)
            let alert = NSAlert(error: error)
            alert.messageText = "Couldn't change Launch at Login"
            alert.runModal()
        }
    }

    @objc private func showSettings() { openSettings() }
}
