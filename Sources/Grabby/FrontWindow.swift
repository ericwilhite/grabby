import AppKit

enum FrontWindow {
    /// The window ID of the frontmost "normal" window on screen (layer 0, reasonably sized,
    /// not owned by Grabby). Uses the frontmost app's topmost window if available, otherwise
    /// the topmost qualifying window of any app. No special permission required for IDs.
    static func frontmostWindowID() -> CGWindowID? {
        let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
        guard let list = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] else {
            return nil
        }
        let ownPID = ProcessInfo.processInfo.processIdentifier
        let frontPID = NSWorkspace.shared.frontmostApplication?.processIdentifier

        func qualifies(_ info: [String: Any], pid: pid_t?) -> CGWindowID? {
            guard let owner = info[kCGWindowOwnerPID as String] as? pid_t, owner != ownPID else { return nil }
            if let pid, owner != pid { return nil }
            guard (info[kCGWindowLayer as String] as? Int) == 0,
                  let number = info[kCGWindowNumber as String] as? CGWindowID else { return nil }
            if let alpha = info[kCGWindowAlpha as String] as? Double, alpha <= 0 { return nil }
            if let b = info[kCGWindowBounds as String] as? [String: CGFloat],
               (b["Width"] ?? 0) < 40 || (b["Height"] ?? 0) < 40 { return nil }
            return number
        }

        // Window list is ordered front to back.
        if let frontPID, frontPID != ownPID {
            for info in list { if let id = qualifies(info, pid: frontPID) { return id } }
        }
        for info in list { if let id = qualifies(info, pid: nil) { return id } }
        return nil
    }
}
