/// A rectangle in screen points (bottom-left origin, like AppKit), kept AppKit-free for tests.
public struct BarRect: Equatable, Sendable {
    public var x, y, width, height: Double
    public init(x: Double, y: Double, width: Double, height: Double) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }
    public var midX: Double { x + width / 2 }
}

/// Where the caption bar goes for the given settings.
public enum BarLayout {
    /// - Parameters:
    ///   - visible: the screen area not covered by the menu bar and Dock.
    ///   - current: the bar's frame right now; a free bar keeps its horizontal center when the width changes.
    /// For `.free`, store the result's origin back into `freeOrigin` so later changes start from it.
    public static func frame(for bar: BarSettings, visible: BarRect, current: BarRect) -> BarRect {
        let width = min(bar.width, visible.width - 16)
        let height = bar.barHeight
        var x: Double
        var y: Double
        switch bar.anchor {
        case .bottom:
            x = visible.midX - width / 2
            y = visible.y + 24
        case .top:
            x = visible.midX - width / 2
            y = visible.y + visible.height - height - 12
        case .free:
            let origin = bar.freeOrigin ?? BarPoint(x: current.x, y: current.y)
            x = origin.x + (current.width - width) / 2
            y = origin.y
            x = min(max(x, visible.x), visible.x + visible.width - width)
            y = min(max(y, visible.y), visible.y + visible.height - height)
        }
        return BarRect(x: x, y: y, width: width, height: height)
    }
}
