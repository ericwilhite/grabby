import AppKit
import Carbon.HIToolbox

enum CaptureMode: Int, CaseIterable {
    case full, window, selection

    var title: String {
        switch self {
        case .full: return "Capture Full Screen"
        case .window: return "Capture Window…"
        case .selection: return "Capture Selection…"
        }
    }

    var shortTitle: String {
        switch self {
        case .full: return "Full Screen"
        case .window: return "Window"
        case .selection: return "Selection"
        }
    }

    var defaultHotkey: Hotkey {
        // ⌥1 / ⌥2 / ⌥3
        switch self {
        case .full: return Hotkey(keyCode: UInt32(kVK_ANSI_1), modifiers: UInt32(optionKey))
        case .window: return Hotkey(keyCode: UInt32(kVK_ANSI_2), modifiers: UInt32(optionKey))
        case .selection: return Hotkey(keyCode: UInt32(kVK_ANSI_3), modifiers: UInt32(optionKey))
        }
    }

    fileprivate var defaultsKey: String { "hotkey.\(self)" }
}

enum Destination: String {
    case file, clipboard
}

/// UserDefaults-backed settings. Posts `Settings.changed` on every write.
final class Settings {
    static let shared = Settings()
    static let changed = Notification.Name("GrabbySettingsChanged")

    private let defaults = UserDefaults.standard

    private enum Key {
        static let saveDirectory = "saveDirectory"
        static let destination = "destination"
        static let filenamePrefix = "filenamePrefix"
        static let clickIconCaptures = "clickIconCaptures"
        static let includeWindowShadow = "includeWindowShadow"
        static let playSound = "playSound"
        static let showConfirmation = "showConfirmation"
        static let captureFrontmostWindowAutomatically = "captureFrontmostWindowAutomatically"
        static let confirmationDuration = "confirmationDuration"
    }

    private init() {
        defaults.register(defaults: [
            Key.clickIconCaptures: false,
            Key.includeWindowShadow: true,
            Key.playSound: true,
            Key.showConfirmation: true,
            Key.captureFrontmostWindowAutomatically: false,
            Key.confirmationDuration: 6.0,
            Key.filenamePrefix: "",
        ])
    }

    static var defaultSaveDirectory: URL {
        FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Screenshots", isDirectory: true)
    }

    var saveDirectory: URL {
        get {
            if let path = defaults.string(forKey: Key.saveDirectory), !path.isEmpty {
                return URL(fileURLWithPath: path, isDirectory: true)
            }
            return Settings.defaultSaveDirectory
        }
        set { defaults.set(newValue.path, forKey: Key.saveDirectory); notify() }
    }

    var destination: Destination {
        get { Destination(rawValue: defaults.string(forKey: Key.destination) ?? "") ?? .file }
        set { defaults.set(newValue.rawValue, forKey: Key.destination); notify() }
    }

    var filenamePrefix: String {
        get { defaults.string(forKey: Key.filenamePrefix) ?? "" }
        set { defaults.set(Settings.sanitizePrefix(newValue), forKey: Key.filenamePrefix); notify() }
    }

    var clickIconCaptures: Bool {
        get { defaults.bool(forKey: Key.clickIconCaptures) }
        set { defaults.set(newValue, forKey: Key.clickIconCaptures); notify() }
    }

    var includeWindowShadow: Bool {
        get { defaults.bool(forKey: Key.includeWindowShadow) }
        set { defaults.set(newValue, forKey: Key.includeWindowShadow); notify() }
    }

    var playSound: Bool {
        get { defaults.bool(forKey: Key.playSound) }
        set { defaults.set(newValue, forKey: Key.playSound); notify() }
    }

    var showConfirmation: Bool {
        get { defaults.bool(forKey: Key.showConfirmation) }
        set { defaults.set(newValue, forKey: Key.showConfirmation); notify() }
    }

    /// Seconds the confirmation panel stays up. 0 = stay until dismissed.
    var confirmationDuration: TimeInterval {
        get { defaults.double(forKey: Key.confirmationDuration) }
        set { defaults.set(newValue, forKey: Key.confirmationDuration); notify() }
    }

    /// Menu choices for the confirmation panel: nil = off, 0 = until dismissed.
    static let confirmationChoices: [(title: String, seconds: TimeInterval?)] = [
        ("Off", nil), ("3 seconds", 3), ("6 seconds", 6), ("10 seconds", 10), ("Until dismissed", 0),
    ]

    var captureFrontmostWindowAutomatically: Bool {
        get { defaults.bool(forKey: Key.captureFrontmostWindowAutomatically) }
        set { defaults.set(newValue, forKey: Key.captureFrontmostWindowAutomatically); notify() }
    }

    // MARK: Hotkeys

    /// nil means "disabled". Absent from defaults means "use the built-in default".
    func hotkey(for mode: CaptureMode) -> Hotkey? {
        guard let dict = defaults.dictionary(forKey: mode.defaultsKey) else { return mode.defaultHotkey }
        if dict["disabled"] as? Bool == true { return nil }
        guard let code = dict["keyCode"] as? Int, let mods = dict["modifiers"] as? Int else { return mode.defaultHotkey }
        return Hotkey(keyCode: UInt32(code), modifiers: UInt32(mods))
    }

    func setHotkey(_ hotkey: Hotkey?, for mode: CaptureMode) {
        if let hotkey {
            defaults.set(["keyCode": Int(hotkey.keyCode), "modifiers": Int(hotkey.modifiers)], forKey: mode.defaultsKey)
        } else {
            defaults.set(["disabled": true], forKey: mode.defaultsKey)
        }
        notify()
    }

    // MARK: Helpers

    @discardableResult
    func ensureSaveDirectoryExists() -> Bool {
        do {
            try FileManager.default.createDirectory(at: saveDirectory, withIntermediateDirectories: true)
            return true
        } catch {
            NSLog("Grabby: could not create \(saveDirectory.path): \(error)")
            return false
        }
    }

    static func sanitizePrefix(_ s: String) -> String {
        s.replacingOccurrences(of: "/", with: "-").replacingOccurrences(of: ":", with: "-")
    }

    private func notify() {
        NotificationCenter.default.post(name: Settings.changed, object: self)
    }
}
