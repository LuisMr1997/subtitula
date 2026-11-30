import Observation

enum BarDragPhase { case changed, ended }

/// UI navigation shared by the menu, the bar and the settings window.
/// The app delegate wires the actions to the real windows.
@Observable
final class WindowRouter {
    var barVisible = false {
        didSet { if barVisible != oldValue { onBarVisibilityChange(barVisible) } }
    }
    /// True while Settings is open: the bar shows sample text if there are no captions yet.
    var previewing = false

    @ObservationIgnored var onBarVisibilityChange: (Bool) -> Void = { _ in }
    @ObservationIgnored var showSettingsAction: () -> Void = {}
    @ObservationIgnored var dragBarAction: (BarDragPhase) -> Void = { _ in }
    @ObservationIgnored var centerBarAction: () -> Void = {}

    func openSettings() { showSettingsAction() }
    func dragBar(_ phase: BarDragPhase) { dragBarAction(phase) }
    func centerBar() { centerBarAction() }
}
