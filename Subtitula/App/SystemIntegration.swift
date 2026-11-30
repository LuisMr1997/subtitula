import AppKit
import SubtitulaCore
import Observation
import ServiceManagement

/// macOS integration: login item, Dock presence and the Desktop shortcut.
@Observable
final class SystemIntegration {
    /// Bumped after register/unregister so views re-read the live status.
    private var loginItemVersion = 0

    var launchAtLogin: Bool {
        get {
            _ = loginItemVersion
            return SMAppService.mainApp.status == .enabled
        }
        set {
            do {
                if newValue { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            } catch {
                Log.app.error("login item: \(error.localizedDescription, privacy: .public)")
            }
            loginItemVersion += 1
        }
    }

    var launchAtLoginNeedsApproval: Bool {
        _ = loginItemVersion
        return SMAppService.mainApp.status == .requiresApproval
    }

    func applyDockPolicy(showInDock: Bool) {
        NSApp.setActivationPolicy(showInDock ? .regular : .accessory)
    }

    /// Finder alias of the running app on the Desktop (replaced if it exists).
    func createDesktopAlias() {
        let fm = FileManager.default
        let alias = fm.urls(for: .desktopDirectory, in: .userDomainMask)[0].appendingPathComponent("Subtitula")
        try? fm.removeItem(at: alias)
        do {
            let bookmark = try Bundle.main.bundleURL.bookmarkData(options: .suitableForBookmarkFile)
            try URL.writeBookmarkData(bookmark, to: alias)
        } catch {
            Log.app.error("desktop alias: \(error.localizedDescription, privacy: .public)")
        }
    }
}
