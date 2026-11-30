import AppKit
import SubtitulaCore
import SwiftUI

/// Borderless floating panel that stays above every window, space and full-screen app.
/// Size and position come from `Preferences.bar`, so they can be set precisely from Settings.
final class CaptionPanelController {
    private let panel: NSPanel
    private let preferences: Preferences
    private var applyingLayout = false
    private var dragStart: (mouse: NSPoint, origin: NSPoint)?

    init(rootView: some View, preferences: Preferences) {
        self.preferences = preferences
        panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 960, height: 150),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered, defer: false)
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.contentView = NSHostingView(rootView: rootView)
        applyLayout()
        observeChanges({ preferences.bar }) { [weak self] _ in self?.applyLayout() }
    }

    var windowNumber: Int { panel.windowNumber }

    func setVisible(_ visible: Bool) {
        if visible { panel.orderFrontRegardless() } else { panel.orderOut(nil) }
    }

    /// Follows the pointer in screen coordinates (SwiftUI swallows the mouse events that
    /// `isMovableByWindowBackground` needs, so the bar moves itself).
    func drag(_ phase: BarDragPhase) {
        let mouse = NSEvent.mouseLocation
        switch phase {
        case .changed:
            if dragStart == nil { dragStart = (mouse, panel.frame.origin) }
            guard let start = dragStart else { return }
            panel.setFrameOrigin(NSPoint(x: start.origin.x + mouse.x - start.mouse.x,
                                         y: start.origin.y + mouse.y - start.mouse.y))
        case .ended:
            dragStart = nil
            // Dragging switches the bar to a free position and remembers it.
            preferences.bar.anchor = .free
            preferences.bar.freeOrigin = BarPoint(x: panel.frame.minX, y: panel.frame.minY)
        }
    }

    func centerHorizontally() {
        guard let screen = panel.screen ?? NSScreen.main else { return }
        preferences.bar.anchor = .free
        preferences.bar.freeOrigin = BarPoint(
            x: screen.visibleFrame.midX - panel.frame.width / 2, y: panel.frame.minY)
    }

    private func applyLayout() {
        guard !applyingLayout, let screen = panel.screen ?? NSScreen.main else { return }
        let bar = preferences.bar
        let frame = BarLayout.frame(for: bar, visible: BarRect(screen.visibleFrame), current: BarRect(panel.frame))
        let rect = NSRect(x: frame.x, y: frame.y, width: frame.width, height: frame.height)
        applyingLayout = true
        panel.setFrame(rect, display: true)
        panel.ignoresMouseEvents = bar.clickThrough
        panel.hasShadow = bar.material == .solid   // Liquid Glass draws its own depth
        panel.appearance = bar.tone.nsAppearance
        applyingLayout = false
        // Remember where a free bar ended up, so the next change starts from here and it never drifts.
        let origin = BarPoint(x: frame.x, y: frame.y)
        if bar.anchor == .free, bar.freeOrigin != origin { preferences.bar.freeOrigin = origin }
    }
}

private extension BarRect {
    init(_ rect: NSRect) {
        self.init(x: rect.minX, y: rect.minY, width: rect.width, height: rect.height)
    }
}
