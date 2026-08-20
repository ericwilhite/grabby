import AppKit

enum CaptureResult {
    case file(URL, NSImage?)
    case clipboard(NSImage?)
}

/// Small floating confirmation panel shown bottom-right after a capture, with a thumbnail and
/// quick actions. Non-activating, never steals focus, auto-dismisses (paused while hovered).
final class CaptureHUD: NSObject {
    static let shared = CaptureHUD()

    private var panel: NSPanel?
    private var dismissTimer: Timer?
    private var current: CaptureResult?

    func show(_ result: CaptureResult) {
        current = result
        dismissTimer?.invalidate()
        panel?.orderOut(nil)

        let content = HUDContentView(result: result, buttons: buttons(for: result))
        content.onBackgroundClick = { [weak self] in self?.dismiss() }
        content.onHover = { [weak self] hovering in
            if hovering { self?.dismissTimer?.invalidate() } else { self?.scheduleDismiss() }
        }
        let size = content.fittingSize
        let p = NSPanel(contentRect: NSRect(origin: .zero, size: size),
                        styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = true
        p.level = .statusBar
        p.hidesOnDeactivate = false
        p.isFloatingPanel = true
        p.becomesKeyOnlyIfNeeded = true
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient, .ignoresCycle]
        p.contentView = content
        p.setFrameOrigin(origin(for: size))
        p.alphaValue = 0
        p.orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.18
            p.animator().alphaValue = 1
        }
        panel = p
        scheduleDismiss()
    }

    /// Renders the current panel to a PNG (used by `--demo-hud-out`; no screen-recording permission needed).
    func snapshot(to url: URL) {
        guard let view = panel?.contentView,
              let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return }
        view.cacheDisplay(in: view.bounds, to: rep)
        try? rep.representation(using: .png, properties: [:])?.write(to: url)
    }

    func dismiss() {
        dismissTimer?.invalidate()
        guard let p = panel else { return }
        panel = nil
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0.25
            p.animator().alphaValue = 0
        }, completionHandler: { p.orderOut(nil) })
    }

    private func scheduleDismiss() {
        dismissTimer?.invalidate()
        let seconds = Settings.shared.confirmationDuration
        guard seconds > 0 else { return } // 0 = stay until dismissed
        dismissTimer = Timer.scheduledTimer(withTimeInterval: seconds, repeats: false) { [weak self] _ in
            self?.dismiss()
        }
    }

    /// Bottom-right of the screen the mouse is on, above the Dock.
    private func origin(for size: NSSize) -> NSPoint {
        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.main ?? NSScreen.screens[0]
        let vf = screen.visibleFrame
        return NSPoint(x: vf.maxX - size.width - 16, y: vf.minY + 16)
    }

    // MARK: Actions

    private func buttons(for result: CaptureResult) -> [NSButton] {
        switch result {
        case .file:
            return [button("Show in Finder", #selector(revealInFinder)), button("Open", #selector(openFile))]
        case .clipboard:
            return [button("Open", #selector(openFile)), button("Save to Folder", #selector(saveClipboardToFolder))]
        }
    }

    private func button(_ title: String, _ action: Selector) -> NSButton {
        let b = NSButton(title: title, target: self, action: action)
        b.bezelStyle = .rounded
        b.controlSize = .small
        b.font = NSFont.systemFont(ofSize: NSFont.smallSystemFontSize)
        return b
    }

    @objc private func revealInFinder() {
        if case .file(let url, _)? = current {
            NSWorkspace.shared.activateFileViewerSelecting([url])
        }
        dismiss()
    }

    @objc private func openFile() {
        switch current {
        case .file(let url, _)?:
            NSWorkspace.shared.open(url)
        case .clipboard?:
            // Materialize the clipboard image as a temp file and open it (Preview by default).
            if let data = Clipboard.pngData() {
                let dir = FileManager.default.temporaryDirectory.appendingPathComponent("Grabby", isDirectory: true)
                try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
                let url = Filename.next(in: dir, prefix: "clipboard_")
                if (try? data.write(to: url)) != nil { NSWorkspace.shared.open(url) }
            }
        case nil:
            break
        }
        dismiss()
    }

    @objc private func saveClipboardToFolder() {
        guard case .clipboard(let image)? = current, let data = Clipboard.pngData() else { dismiss(); return }
        let settings = Settings.shared
        guard settings.ensureSaveDirectoryExists() else { dismiss(); return }
        let url = Filename.next(in: settings.saveDirectory, prefix: settings.filenamePrefix)
        do {
            try data.write(to: url)
            show(.file(url, image)) // flip the panel into "saved" mode with Finder/Open actions
        } catch {
            NSLog("Grabby: could not save clipboard image: \(error)")
            dismiss()
        }
    }
}

enum Clipboard {
    static func image() -> NSImage? {
        NSImage(pasteboard: NSPasteboard.general)
    }

    static func pngData() -> Data? {
        let pb = NSPasteboard.general
        if let png = pb.data(forType: .png) { return png }
        if let tiff = pb.data(forType: .tiff), let rep = NSBitmapImageRep(data: tiff) {
            return rep.representation(using: .png, properties: [:])
        }
        return nil
    }
}

// MARK: - Content view

private final class HUDContentView: NSVisualEffectView {
    var onBackgroundClick: (() -> Void)?
    var onHover: ((Bool) -> Void)?

    init(result: CaptureResult, buttons: [NSButton]) {
        super.init(frame: .zero)
        material = .popover
        blendingMode = .behindWindow
        state = .active
        wantsLayer = true
        layer?.cornerRadius = 12
        layer?.masksToBounds = true

        let image: NSImage?
        let title: String
        let subtitle: String
        switch result {
        case .file(let url, let img):
            image = img
            title = "Screenshot saved"
            subtitle = (url.path as NSString).abbreviatingWithTildeInPath
        case .clipboard(let img):
            image = img
            title = "Copied to clipboard"
            subtitle = HUDContentView.dimensions(of: img) ?? "PNG image"
        }

        let thumb = NSImageView()
        thumb.image = image
        thumb.imageScaling = .scaleProportionallyUpOrDown
        thumb.wantsLayer = true
        thumb.layer?.cornerRadius = 6
        thumb.layer?.masksToBounds = true
        thumb.layer?.borderWidth = 1
        thumb.layer?.borderColor = NSColor.separatorColor.cgColor
        let thumbHeight: CGFloat = 60
        var thumbWidth: CGFloat = 80
        if let image, image.size.height > 0 {
            thumbWidth = min(120, max(36, thumbHeight * image.size.width / image.size.height))
        }
        thumb.translatesAutoresizingMaskIntoConstraints = false
        thumb.widthAnchor.constraint(equalToConstant: thumbWidth).isActive = true
        thumb.heightAnchor.constraint(equalToConstant: thumbHeight).isActive = true

        let titleLabel = NSTextField(labelWithString: title)
        titleLabel.font = NSFont.boldSystemFont(ofSize: 13)
        let subLabel = NSTextField(labelWithString: subtitle)
        subLabel.font = NSFont.systemFont(ofSize: 11)
        subLabel.textColor = .secondaryLabelColor
        subLabel.lineBreakMode = .byTruncatingMiddle
        subLabel.preferredMaxLayoutWidth = 260
        subLabel.widthAnchor.constraint(lessThanOrEqualToConstant: 260).isActive = true

        let buttonRow = NSStackView(views: buttons)
        buttonRow.orientation = .horizontal
        buttonRow.spacing = 6

        let text = NSStackView(views: [titleLabel, subLabel, buttonRow])
        text.orientation = .vertical
        text.alignment = .leading
        text.spacing = 4
        text.setCustomSpacing(8, after: subLabel)

        let root = NSStackView(views: [thumb, text])
        root.orientation = .horizontal
        root.alignment = .centerY
        root.spacing = 12
        root.edgeInsets = NSEdgeInsets(top: 12, left: 12, bottom: 12, right: 14)
        root.translatesAutoresizingMaskIntoConstraints = false
        addSubview(root)
        NSLayoutConstraint.activate([
            root.topAnchor.constraint(equalTo: topAnchor),
            root.bottomAnchor.constraint(equalTo: bottomAnchor),
            root.leadingAnchor.constraint(equalTo: leadingAnchor),
            root.trailingAnchor.constraint(equalTo: trailingAnchor),
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private static func dimensions(of image: NSImage?) -> String? {
        guard let rep = image?.representations.first else { return nil }
        return "\(rep.pixelsWide) × \(rep.pixelsHigh) px"
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
                                       owner: self, userInfo: nil))
    }

    override func mouseEntered(with event: NSEvent) { onHover?(true) }
    override func mouseExited(with event: NSEvent) { onHover?(false) }
    override func mouseDown(with event: NSEvent) { onBackgroundClick?() }
}
