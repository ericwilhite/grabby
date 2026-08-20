import AppKit
import ServiceManagement

/// Launch-at-login via SMAppService. Grabby registers itself the first time it runs from an
/// Applications folder (so dev builds in a checkout don't create stale login items); the user can
/// turn it off from the menu bar or Settings at any time.
enum LoginItem {
    private static let autoRegisteredKey = "loginItemAutoRegistered"

    static var isAvailable: Bool { Bundle.main.bundleIdentifier != nil }

    static var isEnabled: Bool {
        guard isAvailable else { return false }
        return SMAppService.mainApp.status == .enabled
    }

    /// True when macOS has the item but the user must approve it in System Settings → General → Login Items.
    static var requiresApproval: Bool {
        guard isAvailable else { return false }
        return SMAppService.mainApp.status == .requiresApproval
    }

    static func setEnabled(_ enabled: Bool) throws {
        guard isAvailable else { return }
        if enabled { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
        UserDefaults.standard.set(true, forKey: autoRegisteredKey) // user has expressed a preference; never auto-register again
    }

    /// Called at launch. Registers once, only for installed copies, and never overrides a user's choice.
    static func registerOnFirstLaunchIfAppropriate() {
        guard isAvailable, !UserDefaults.standard.bool(forKey: autoRegisteredKey), isInstalledLocation else { return }
        UserDefaults.standard.set(true, forKey: autoRegisteredKey)
        do {
            try SMAppService.mainApp.register()
        } catch {
            NSLog("Grabby: could not register login item: \(error)")
        }
    }

    /// /Applications, ~/Applications, or any subfolder of those.
    static var isInstalledLocation: Bool {
        let path = Bundle.main.bundleURL.path
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        return path.hasPrefix("/Applications/") || path.hasPrefix(home + "/Applications/")
    }

    static func openSystemSettings() {
        SMAppService.openSystemSettingsLoginItems()
    }
}
