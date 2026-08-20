import AppKit

/// Drives /usr/sbin/screencapture.
final class Capturer {
    private let settings: Settings
    private(set) var lastSavedURL: URL?

    init(settings: Settings) {
        self.settings = settings
    }

    func capture(_ mode: CaptureMode, to override: Destination? = nil) {
        let destination = override ?? settings.destination
        var args: [String] = ["-t", "png"]
        if !settings.playSound { args.append("-x") }

        switch mode {
        case .full:
            break
        case .selection:
            args.append("-i")
        case .window:
            // Default: native picker (hover highlights a window, click captures it).
            // Optional: grab the frontmost window automatically without any interaction.
            if settings.captureFrontmostWindowAutomatically, let id = FrontWindow.frontmostWindowID() {
                args += ["-l", String(id)]
            } else {
                args.append("-w")
            }
            if !settings.includeWindowShadow { args.append("-o") }
        }

        var outputURL: URL?
        switch destination {
        case .clipboard:
            args.append("-c")
        case .file:
            guard settings.ensureSaveDirectoryExists() else {
                alert("Can't save screenshots", "The folder \(settings.saveDirectory.path) could not be created.")
                return
            }
            let url = Filename.next(in: settings.saveDirectory, prefix: settings.filenamePrefix)
            outputURL = url
            args.append(url.path)
        }

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
        process.arguments = args
        process.terminationHandler = { [weak self] proc in
            DispatchQueue.main.async { self?.finished(proc, outputURL: outputURL) }
        }
        do {
            try process.run()
        } catch {
            alert("Couldn't run screencapture", error.localizedDescription)
        }
    }

    private func finished(_ process: Process, outputURL: URL?) {
        // Non-zero status = user cancelled (Esc) or capture failed; stay quiet.
        guard process.terminationStatus == 0 else { return }
        if let url = outputURL {
            guard FileManager.default.fileExists(atPath: url.path) else { return }
            lastSavedURL = url
            if settings.showConfirmation { CaptureHUD.shared.show(.file(url, NSImage(contentsOf: url))) }
        } else if settings.showConfirmation {
            CaptureHUD.shared.show(.clipboard(Clipboard.image()))
        }
    }

    private func alert(_ title: String, _ message: String) {
        let a = NSAlert()
        a.messageText = title
        a.informativeText = message
        NSApp.activate(ignoringOtherApps: true)
        a.runModal()
    }
}
