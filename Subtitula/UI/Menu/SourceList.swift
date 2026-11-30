import AppKit
import SubtitulaCore
import SwiftUI

/// Audio sources as selectable rows with the app icon.
struct SourceList: View {
    @Environment(CaptioningSession.self) private var session
    @Environment(Preferences.self) private var preferences

    var body: some View {
        VStack(spacing: 2) {
            ForEach(session.sources) { source in
                SourceRow(source: source, selected: source.id == preferences.general.sourceID) {
                    select(source)
                }
            }
        }
    }

    private func select(_ source: AudioSource) {
        guard preferences.general.sourceID != source.id else { return }
        preferences.general.sourceID = source.id
        if session.isListening {
            session.stop()
            Task { await session.start() }
        }
    }
}

struct SourceRow: View {
    let source: AudioSource
    let selected: Bool
    let action: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                SourceIcon(source: source).frame(width: 22, height: 22)
                Text(verbatim: source.name).lineLimit(1)
                Spacer()
                if selected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(.tint)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .contentShape(.rect)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(selected ? AnyShapeStyle(.tint.opacity(0.15)) : AnyShapeStyle(.primary.opacity(hovering ? 0.06 : 0)))
            )
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
    }
}

struct SourceIcon: View {
    let source: AudioSource

    var body: some View {
        if source.isSystem {
            Image(systemName: "speaker.wave.2.fill")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 22, height: 22)
                .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(.blue.gradient))
        } else if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: source.id) {
            Image(nsImage: NSWorkspace.shared.icon(forFile: url.path)).resizable()
        } else {
            Image(systemName: "app.dashed").foregroundStyle(.secondary)
        }
    }
}
