import AppKit
import Carbon.HIToolbox

/// Click to record a shortcut. Esc cancels, Delete clears. Function keys are accepted
/// without modifiers; anything else needs ⌘, ⌃ or ⌥.
final class HotkeyRecorderView: NSView {
    var hotkey: Hotkey? {
        didSet { needsDisplay = true }
    }
    var onChange: ((Hotkey?) -> Void)?
    var onRecordingChanged: ((Bool) -> Void)?

    private(set) var isRecording = false {
        didSet {
            if oldValue != isRecording {
                needsDisplay = true
                onRecordingChanged?(isRecording)
            }
        }
    }

    override var intrinsicContentSize: NSSize { NSSize(width: 150, height: 24) }
    override var acceptsFirstResponder: Bool { true }
    override var focusRingMaskBounds: NSRect { bounds }

    override func drawFocusRingMask() {
        NSBezierPath(roundedRect: bounds, xRadius: 6, yRadius: 6).fill()
    }

    override func mouseDown(with event: NSEvent) {
        if isRecording {
            window?.makeFirstResponder(nil)
        } else {
            window?.makeFirstResponder(self)
        }
    }

    override func becomeFirstResponder() -> Bool {
        isRecording = true
        return true
    }

    override func resignFirstResponder() -> Bool {
        isRecording = false
        return true
    }

    // Intercept ⌘-shortcuts (e.g. ⌘Q) before the menu bar sees them while recording.
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        guard isRecording else { return false }
        keyDown(with: event)
        return true
    }

    override func keyDown(with event: NSEvent) {
        guard isRecording else { super.keyDown(with: event); return }
        let code = Int(event.keyCode)
        let mods = Hotkey.carbonModifiers(from: event.modifierFlags)

        if code == kVK_Escape && mods == 0 {
            window?.makeFirstResponder(nil)
            return
        }
        if (code == kVK_Delete || code == kVK_ForwardDelete) && mods == 0 {
            set(nil)
            return
        }
        let candidate = Hotkey(keyCode: UInt32(code), modifiers: mods)
        let hasRealModifier = mods & UInt32(cmdKey | controlKey | optionKey) != 0
        guard candidate.isFunctionKey || hasRealModifier else {
            NSSound.beep()
            return
        }
        set(candidate)
    }

    private func set(_ new: Hotkey?) {
        hotkey = new
        onChange?(new)
        window?.makeFirstResponder(nil)
    }

    override func draw(_ dirtyRect: NSRect) {
        let path = NSBezierPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), xRadius: 6, yRadius: 6)
        (isRecording ? NSColor.controlAccentColor.withAlphaComponent(0.15) : NSColor.controlBackgroundColor).setFill()
        path.fill()
        (isRecording ? NSColor.controlAccentColor : NSColor.separatorColor).setStroke()
        path.stroke()

        let text: String
        let color: NSColor
        if isRecording {
            text = "Type shortcut…"
            color = .secondaryLabelColor
        } else if let hotkey {
            text = hotkey.displayString
            color = .labelColor
        } else {
            text = "None"
            color = .tertiaryLabelColor
        }
        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: NSFont.systemFontSize),
            .foregroundColor: color,
        ]
        let size = text.size(withAttributes: attrs)
        let origin = NSPoint(x: (bounds.width - size.width) / 2, y: (bounds.height - size.height) / 2)
        text.draw(at: origin, withAttributes: attrs)
    }
}
