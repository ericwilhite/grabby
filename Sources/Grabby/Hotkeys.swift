import AppKit
import Carbon.HIToolbox

/// A global keyboard shortcut in Carbon terms (virtual key code + Carbon modifier mask).
struct Hotkey: Equatable {
    var keyCode: UInt32
    var modifiers: UInt32

    static let functionKeyCodes: [UInt32: Int] = [
        UInt32(kVK_F1): 1, UInt32(kVK_F2): 2, UInt32(kVK_F3): 3, UInt32(kVK_F4): 4, UInt32(kVK_F5): 5,
        UInt32(kVK_F6): 6, UInt32(kVK_F7): 7, UInt32(kVK_F8): 8, UInt32(kVK_F9): 9, UInt32(kVK_F10): 10,
        UInt32(kVK_F11): 11, UInt32(kVK_F12): 12, UInt32(kVK_F13): 13, UInt32(kVK_F14): 14, UInt32(kVK_F15): 15,
        UInt32(kVK_F16): 16, UInt32(kVK_F17): 17, UInt32(kVK_F18): 18, UInt32(kVK_F19): 19, UInt32(kVK_F20): 20,
    ]

    var isFunctionKey: Bool { Hotkey.functionKeyCodes[keyCode] != nil }

    static func carbonModifiers(from flags: NSEvent.ModifierFlags) -> UInt32 {
        var mods: UInt32 = 0
        if flags.contains(.command) { mods |= UInt32(cmdKey) }
        if flags.contains(.option) { mods |= UInt32(optionKey) }
        if flags.contains(.control) { mods |= UInt32(controlKey) }
        if flags.contains(.shift) { mods |= UInt32(shiftKey) }
        return mods
    }

    var cocoaModifiers: NSEvent.ModifierFlags {
        var flags: NSEvent.ModifierFlags = []
        if modifiers & UInt32(cmdKey) != 0 { flags.insert(.command) }
        if modifiers & UInt32(optionKey) != 0 { flags.insert(.option) }
        if modifiers & UInt32(controlKey) != 0 { flags.insert(.control) }
        if modifiers & UInt32(shiftKey) != 0 { flags.insert(.shift) }
        return flags
    }

    /// e.g. "⌃⌥⇧⌘3", "F13"
    var displayString: String {
        var s = ""
        if modifiers & UInt32(controlKey) != 0 { s += "⌃" }
        if modifiers & UInt32(optionKey) != 0 { s += "⌥" }
        if modifiers & UInt32(shiftKey) != 0 { s += "⇧" }
        if modifiers & UInt32(cmdKey) != 0 { s += "⌘" }
        return s + Hotkey.keyName(for: keyCode)
    }

    /// Character usable as an NSMenuItem key equivalent (display only in a menubar app).
    var menuKeyEquivalent: String {
        if let n = Hotkey.functionKeyCodes[keyCode] {
            return String(utf16CodeUnits: [unichar(NSF1FunctionKey + n - 1)], count: 1)
        }
        if let special = Hotkey.specialKeyEquivalents[keyCode] { return special }
        return Hotkey.translate(keyCode: keyCode)?.lowercased() ?? ""
    }

    private static let specialKeyEquivalents: [UInt32: String] = [
        UInt32(kVK_Space): " ", UInt32(kVK_Return): "\r", UInt32(kVK_Tab): "\t",
        UInt32(kVK_Delete): "\u{8}", UInt32(kVK_ForwardDelete): String(utf16CodeUnits: [unichar(NSDeleteFunctionKey)], count: 1),
        UInt32(kVK_LeftArrow): String(utf16CodeUnits: [unichar(NSLeftArrowFunctionKey)], count: 1),
        UInt32(kVK_RightArrow): String(utf16CodeUnits: [unichar(NSRightArrowFunctionKey)], count: 1),
        UInt32(kVK_UpArrow): String(utf16CodeUnits: [unichar(NSUpArrowFunctionKey)], count: 1),
        UInt32(kVK_DownArrow): String(utf16CodeUnits: [unichar(NSDownArrowFunctionKey)], count: 1),
        UInt32(kVK_Home): String(utf16CodeUnits: [unichar(NSHomeFunctionKey)], count: 1),
        UInt32(kVK_End): String(utf16CodeUnits: [unichar(NSEndFunctionKey)], count: 1),
        UInt32(kVK_PageUp): String(utf16CodeUnits: [unichar(NSPageUpFunctionKey)], count: 1),
        UInt32(kVK_PageDown): String(utf16CodeUnits: [unichar(NSPageDownFunctionKey)], count: 1),
    ]

    private static let specialNames: [UInt32: String] = [
        UInt32(kVK_Space): "Space", UInt32(kVK_Return): "↩", UInt32(kVK_Tab): "⇥", UInt32(kVK_Escape): "⎋",
        UInt32(kVK_Delete): "⌫", UInt32(kVK_ForwardDelete): "⌦",
        UInt32(kVK_LeftArrow): "←", UInt32(kVK_RightArrow): "→", UInt32(kVK_UpArrow): "↑", UInt32(kVK_DownArrow): "↓",
        UInt32(kVK_Home): "↖", UInt32(kVK_End): "↘", UInt32(kVK_PageUp): "⇞", UInt32(kVK_PageDown): "⇟",
        UInt32(kVK_ANSI_KeypadEnter): "⌤", UInt32(kVK_ANSI_KeypadClear): "⌧",
    ]

    static func keyName(for keyCode: UInt32) -> String {
        if let n = functionKeyCodes[keyCode] { return "F\(n)" }
        if let s = specialNames[keyCode] { return s }
        return translate(keyCode: keyCode)?.uppercased() ?? "?"
    }

    /// Character produced by a key code under the current keyboard layout (no modifiers).
    private static func translate(keyCode: UInt32) -> String? {
        guard let source = TISCopyCurrentKeyboardLayoutInputSource()?.takeRetainedValue(),
              let layoutPtr = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData) else {
            return nil
        }
        let layoutData = Unmanaged<CFData>.fromOpaque(layoutPtr).takeUnretainedValue() as Data
        var deadKeyState: UInt32 = 0
        var length = 0
        var chars = [UniChar](repeating: 0, count: 4)
        let status = layoutData.withUnsafeBytes { buf -> OSStatus in
            UCKeyTranslate(buf.baseAddress!.assumingMemoryBound(to: UCKeyboardLayout.self),
                           UInt16(keyCode), UInt16(kUCKeyActionDisplay), 0, UInt32(LMGetKbdType()),
                           UInt32(kUCKeyTranslateNoDeadKeysMask), &deadKeyState, chars.count, &length, &chars)
        }
        guard status == noErr, length > 0 else { return nil }
        let s = String(utf16CodeUnits: chars, count: length)
        return s.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : s
    }
}

/// Registers global hotkeys with Carbon's RegisterEventHotKey (no Accessibility permission needed).
final class HotkeyManager {
    var onTrigger: ((CaptureMode) -> Void)?

    private var refs: [CaptureMode: EventHotKeyRef] = [:]
    private var handlerRef: EventHandlerRef?
    private static let signature: OSType = "GRBY".utf8.reduce(0) { ($0 << 8) | OSType($1) }

    init() {
        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let callback: EventHandlerUPP = { _, event, userData in
            guard let event, let userData else { return OSStatus(eventNotHandledErr) }
            var hotkeyID = EventHotKeyID()
            let status = GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                                           nil, MemoryLayout<EventHotKeyID>.size, nil, &hotkeyID)
            guard status == noErr else { return status }
            let manager = Unmanaged<HotkeyManager>.fromOpaque(userData).takeUnretainedValue()
            manager.handle(id: hotkeyID.id)
            return noErr
        }
        InstallEventHandler(GetApplicationEventTarget(), callback, 1, &eventType,
                            Unmanaged.passUnretained(self).toOpaque(), &handlerRef)
    }

    deinit {
        unregisterAll()
        if let handlerRef { RemoveEventHandler(handlerRef) }
    }

    /// (Re)registers every enabled hotkey from settings.
    func apply(_ settings: Settings) {
        unregisterAll()
        for mode in CaptureMode.allCases {
            guard let hotkey = settings.hotkey(for: mode) else { continue }
            var ref: EventHotKeyRef?
            let id = EventHotKeyID(signature: HotkeyManager.signature, id: UInt32(mode.rawValue))
            let status = RegisterEventHotKey(hotkey.keyCode, hotkey.modifiers, id, GetApplicationEventTarget(), 0, &ref)
            if status == noErr, let ref {
                refs[mode] = ref
            } else {
                NSLog("Grabby: could not register hotkey \(hotkey.displayString) for \(mode) (status \(status))")
            }
        }
    }

    func unregisterAll() {
        for (_, ref) in refs { UnregisterEventHotKey(ref) }
        refs.removeAll()
    }

    private func handle(id: UInt32) {
        guard let mode = CaptureMode(rawValue: Int(id)) else { return }
        onTrigger?(mode)
    }
}
