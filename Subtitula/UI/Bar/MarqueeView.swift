import SubtitulaCore
import SwiftUI

/// One-line ticker. Lines only grow, so the scroll is exact: nothing is skipped or repeated.
/// It scrolls at a reading speed and accelerates when it falls behind, so the newest words
/// reach the right edge within ~1-2 s.
struct MarqueeView: View {
    let lines: [CaptionLine]
    let placeholder: String
    let bar: BarSettings

    @State private var offset: CGFloat = 0
    @State private var contentWidth: CGFloat = 0
    @State private var containerWidth: CGFloat = 0
    @State private var itemWidths: [UUID: CGFloat] = [:]
    @State private var lastTick: Date?

    private let spacing: CGFloat = 40
    private var items: [CaptionLine] { Array(lines.suffix(30)) }
    private var target: CGFloat { max(0, contentWidth - containerWidth) }

    var body: some View {
        GeometryReader { geo in
            TimelineView(.animation(minimumInterval: nil, paused: offset >= target - 0.5)) { context in
                content
                    .offset(x: -offset)
                    .frame(width: geo.size.width, height: geo.size.height, alignment: .leading)
                    .clipped()
                    .onChange(of: context.date) { _, now in step(now) }
            }
            .onAppear { containerWidth = geo.size.width }
            .onChange(of: geo.size.width) { _, width in containerWidth = width }
        }
        .padding(.trailing, 22)
        .mask(
            LinearGradient(
                stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.06),
                        .init(color: .black, location: 1)],
                startPoint: .leading, endPoint: .trailing)
        )
        .onChange(of: items.first?.id) { old, _ in
            // Oldest sentence dropped off the list: shift so the visible text does not jump.
            if let old, let width = itemWidths[old] { offset = max(0, offset - width - spacing) }
        }
        .onChange(of: lines.isEmpty) { _, empty in if empty { offset = 0 } }
    }

    private var content: some View {
        let style = CaptionStyle(bar: bar)
        return HStack(spacing: spacing) {
            if items.isEmpty {
                Text(verbatim: placeholder)
                    .font(.system(size: bar.fontSize * 0.8, weight: .medium))
                    .foregroundStyle(style.secondary)
            }
            ForEach(items) { line in
                HStack(spacing: spacing) {
                    Text(verbatim: line.translation)
                        .font(.system(size: bar.fontSize, weight: bar.weight))
                        .foregroundStyle(style.primary)
                        .lineLimit(1)
                        .fixedSize()
                    if line.id != items.last?.id {
                        Circle().fill(style.tertiary).frame(width: 5, height: 5)
                    }
                }
                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { itemWidths[line.id] = $0 }
            }
        }
        .fixedSize()
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { contentWidth = $0 }
    }

    private func step(_ now: Date) {
        let dt = min(0.05, lastTick.map { now.timeIntervalSince($0) } ?? 0)
        lastTick = now
        if offset > target {  // container got wider
            offset = target
            return
        }
        let speed = max(bar.marqueeSpeed, (target - offset) * 1.5)
        offset = min(target, offset + speed * dt)
    }
}
