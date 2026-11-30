import SubtitulaCore
import SwiftUI

/// Container: reads session, preferences and router, and composes the presentational bar.
struct CaptionBarView: View {
    @Environment(CaptioningSession.self) private var session
    @Environment(Preferences.self) private var preferences
    @Environment(WindowRouter.self) private var router
    /// The settings preview renders the bar without controls or dragging.
    var isPreview = false
    @State private var hovering = false

    var body: some View {
        let bar = preferences.bar
        let lines = session.lines.isEmpty && (router.previewing || isPreview) ? CaptionLine.samples : session.lines
        HStack(spacing: 0) {
            SpeakingIndicator(
                speaking: session.speaking || isPreview, active: session.isListening || router.previewing || isPreview,
                bar: bar)
                .frame(width: 44)
            Group {
                switch bar.style {
                case .subtitles: SubtitlesView(lines: lines, placeholder: session.placeholder, bar: bar)
                case .marquee: MarqueeView(lines: lines, placeholder: session.placeholder, bar: bar)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .overlay(alignment: .topTrailing) {
            if !isPreview {
                BarControls(
                    isListening: session.isListening, toggle: session.toggle,
                    openSettings: router.openSettings, hide: { router.barVisible = false })
                    .opacity(hovering ? 1 : 0)
                    .animation(.smooth(duration: 0.2), value: hovering)
            }
        }
        .contentShape(.rect)
        .gesture(
            DragGesture(minimumDistance: 2, coordinateSpace: .global)
                .onChanged { _ in router.dragBar(.changed) }
                .onEnded { _ in router.dragBar(.ended) },
            isEnabled: !isPreview
        )
        .modifier(BarSurface(bar: bar))
        .onHover { hovering = $0 }
    }
}

/// Text styles: a custom color, or the hierarchical system styles that adapt to the glass.
struct CaptionStyle {
    let bar: BarSettings

    var primary: AnyShapeStyle { bar.customTextColor.map { AnyShapeStyle($0) } ?? AnyShapeStyle(.primary) }
    var secondary: AnyShapeStyle {
        bar.customTextColor.map { AnyShapeStyle($0.opacity(0.55)) } ?? AnyShapeStyle(.secondary)
    }
    var tertiary: AnyShapeStyle {
        bar.customTextColor.map { AnyShapeStyle($0.opacity(0.4)) } ?? AnyShapeStyle(.tertiary)
    }
}

/// Liquid Glass surface (regular or clear, optionally tinted) or a solid color.
struct BarSurface: ViewModifier {
    let bar: BarSettings

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: bar.cornerRadius, style: .continuous)
        if bar.material == .solid {
            content.background(shape.fill(bar.backgroundColor)).clipShape(shape)
        } else {
            content.clipShape(shape).glassEffect(bar.glass, in: shape)
        }
    }
}

/// Waveform that animates only while someone is talking: a sentence is coming,
/// without showing text that could still change.
struct SpeakingIndicator: View {
    let speaking: Bool
    let active: Bool
    let bar: BarSettings

    var body: some View {
        let style = CaptionStyle(bar: bar)
        Image(systemName: "waveform")
            .font(.system(size: max(14, bar.fontSize * 0.62), weight: .semibold))
            .foregroundStyle(speaking ? style.primary : style.tertiary)
            .symbolEffect(.variableColor.iterative.dimInactiveLayers, isActive: speaking)
            .opacity(active ? 1 : 0.35)
            .accessibilityLabel(speaking ? Text("Alguien está hablando") : Text("En silencio"))
    }
}

/// Buttons shown while hovering the bar.
struct BarControls: View {
    let isListening: Bool
    let toggle: () -> Void
    let openSettings: () -> Void
    let hide: () -> Void

    var body: some View {
        HStack(spacing: 14) {
            Button(action: toggle) { Image(systemName: isListening ? "pause.fill" : "play.fill") }
                .help(isListening ? Text("Pausar") : Text("Empezar"))
            Button(action: openSettings) { Image(systemName: "slider.horizontal.3") }
                .help(Text("Apariencia"))
            Button(action: hide) { Image(systemName: "xmark") }
                .help(Text("Ocultar barra"))
        }
        .buttonStyle(.plain)
        .font(.system(size: 12, weight: .bold))
        .foregroundStyle(.secondary)
        .padding(.horizontal, 16)
        .padding(.top, 10)
    }
}
