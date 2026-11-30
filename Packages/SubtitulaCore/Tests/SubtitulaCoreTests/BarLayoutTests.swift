import Testing
@testable import SubtitulaCore

@Suite("BarLayout")
struct BarLayoutTests {
    private let screen = BarRect(x: 0, y: 0, width: 1500, height: 900)

    private func layout(_ bar: inout BarSettings, current: BarRect) -> BarRect {
        let frame = BarLayout.frame(for: bar, visible: screen, current: current)
        if bar.anchor == .free { bar.freeOrigin = BarPoint(x: frame.x, y: frame.y) }
        return frame
    }

    @Test func bottomAnchorCentersAboveTheDock() {
        let bar = BarSettings()
        let f = BarLayout.frame(for: bar, visible: screen, current: BarRect(x: 0, y: 0, width: 10, height: 10))
        #expect(f.width == 960)
        #expect(f.midX == 750)
        #expect(f.y == 24)
    }

    @Test func freeWidthChangeKeepsTheCenterAndIsStableAfterwards() {
        var bar = BarSettings()
        bar.anchor = .free
        bar.freeOrigin = BarPoint(x: 100, y: 300)
        var frame = layout(&bar, current: BarRect(x: 100, y: 300, width: 960, height: bar.barHeight))
        let center = frame.midX
        bar.width = 860
        frame = layout(&bar, current: frame)
        #expect(frame.midX == center)
        bar.fontSize = 30          // any later change must not move it again
        let again = layout(&bar, current: frame)
        #expect(again.midX == center)
        #expect(again.y == frame.y)
    }

    @Test func applyingTwiceGivesTheSameFrame() {
        var bar = BarSettings()
        bar.anchor = .free
        bar.freeOrigin = BarPoint(x: 40, y: 60)
        let first = layout(&bar, current: BarRect(x: 0, y: 0, width: 500, height: 80))
        #expect(layout(&bar, current: first) == first)
    }

    @Test func freePositionIsClampedToTheScreen() {
        var bar = BarSettings()
        bar.anchor = .free
        bar.freeOrigin = BarPoint(x: 5_000, y: -200)
        let f = layout(&bar, current: BarRect(x: 5_000, y: -200, width: 960, height: 120))
        #expect(f.x + f.width <= screen.x + screen.width)
        #expect(f.y >= screen.y)
    }
}
