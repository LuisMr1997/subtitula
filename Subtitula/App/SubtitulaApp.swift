import AppKit
import SubtitulaCore
import SwiftUI

@main
struct SubtitulaApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate

    var body: some Scene {
        MenuBarExtra {
            MenuView().withAppEnvironment(delegate)
        } label: {
            Image(systemName: delegate.session.isListening ? "captions.bubble.fill" : "captions.bubble")
        }
        .menuBarExtraStyle(.window)
    }
}

/// Composition root: creates the shared objects and the windows, and wires them together.
final class AppDelegate: NSObject, NSApplicationDelegate {
    let preferences = Preferences(defaults: AppDelegate.preferencesStore)
    let router = WindowRouter()
    let system = SystemIntegration()
    private(set) lazy var session = CaptioningSession(preferences: preferences)
    private var panel: CaptionPanelController?
    private var settingsWindow: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let panel = CaptionPanelController(rootView: CaptionBarView().withAppEnvironment(self), preferences: preferences)
        self.panel = panel
        router.onBarVisibilityChange = { [weak panel] in panel?.setVisible($0) }
        router.showSettingsAction = { [weak self] in self?.showSettings() }
        router.dragBarAction = { [weak panel] in panel?.drag($0) }
        router.centerBarAction = { [weak panel] in panel?.centerHorizontally() }

        #if DIAGNOSTICS
        if Diagnostics.run(arguments: CommandLine.arguments, app: self) { return }
        #endif

        system.applyDockPolicy(showInDock: preferences.general.showInDock)
        observeChanges({ [preferences] in preferences.general.showInDock }) { [weak self] in
            self?.system.applyDockPolicy(showInDock: $0)
        }
        // Starting to translate always brings the bar back, even if it was hidden.
        observeChanges({ [session] in session.isListening }) { [weak self] listening in
            if listening { self?.router.barVisible = true }
        }
        session.refreshSources()
        router.barVisible = true
        // Warm the models in the background so the first "Empezar" is instant.
        Task {
            try? await session.loadModels()
            if preferences.general.autoStart { await session.start() }
        }
    }

    /// Opening Subtitula again (Desktop, Dock, Launchpad, Spotlight) shows the settings and the bar.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        router.barVisible = true
        showSettings()
        return true
    }

    func showSettings(activate: Bool = true) {
        if settingsWindow == nil {
            let window = NSWindow(contentViewController: NSHostingController(rootView: SettingsView().withAppEnvironment(self)))
            window.title = String(localized: "Ajustes de Subtitula")
            window.styleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]
            window.titlebarAppearsTransparent = true
            window.toolbarStyle = .unified
            window.isReleasedWhenClosed = false
            window.setContentSize(NSSize(width: 820, height: 620))
            window.setFrameAutosaveName("SubtitulaSettings")
            window.center()
            settingsWindow = window
        }
        if activate {
            NSApp.activate()
            settingsWindow?.makeKeyAndOrderFront(nil)
        } else {
            settingsWindow?.orderFrontRegardless()
        }
    }

    var settingsWindowNumber: Int? { settingsWindow?.windowNumber }

    /// Diagnostics runs use their own store so they never change the user's settings.
    private static var preferencesStore: UserDefaults {
        #if DIAGNOSTICS
        if CommandLine.arguments.contains(where: { $0.hasPrefix("--selftest") }),
           let store = UserDefaults(suiteName: "com.luismarin.Subtitula.diagnostics")
        {
            return store
        }
        #endif
        return .standard
    }
    var barWindowNumber: Int? { panel?.windowNumber }
}

extension View {
    /// Injects the app's shared objects into a view hierarchy hosted outside the main scene.
    func withAppEnvironment(_ app: AppDelegate) -> some View {
        environment(app.session)
            .environment(app.preferences)
            .environment(app.router)
            .environment(app.system)
    }
}
