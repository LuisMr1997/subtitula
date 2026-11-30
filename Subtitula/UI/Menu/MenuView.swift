import AppKit
import SubtitulaCore
import SwiftUI

/// Menu bar popover: status, main action, audio source, language and bar shortcuts.
struct MenuView: View {
    @Environment(CaptioningSession.self) private var session
    @Environment(Preferences.self) private var preferences
    @Environment(WindowRouter.self) private var router

    var body: some View {
        @Bindable var preferences = preferences
        @Bindable var router = router
        VStack(alignment: .leading, spacing: 14) {
            MenuHeader()
            primaryButton
            statusDetails

            SectionTitle("Escuchar")
            SourceList()

            SectionTitle("Idioma original")
            Picker("Idioma original", selection: $preferences.general.language) {
                ForEach(SpokenLanguage.all) { Text($0.name).tag($0.code) }
            }
            .labelsHidden()
            .pickerStyle(.menu)

            SectionTitle("Barra")
            Picker("Estilo", selection: $preferences.bar.style) {
                Text("Subtítulos").tag(BarStyle.subtitles)
                Text("Marquesina").tag(BarStyle.marquee)
            }
            .labelsHidden()
            .pickerStyle(.segmented)
            SwitchRow("Mostrar barra", isOn: $router.barVisible)
            SwitchRow("Fijar barra (los clics la atraviesan)", isOn: $preferences.bar.clickThrough)

            Divider()
            footer
        }
        .padding(16)
        .frame(width: 340)
        .onAppear { session.refreshSources() }
    }

    private var primaryButton: some View {
        Button(action: session.toggle) {
            Label(session.isListening ? "Detener traducción" : "Empezar a traducir",
                  systemImage: session.isListening ? "stop.fill" : "waveform")
                .font(.body.weight(.semibold))
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.glassProminent)
        .tint(session.isListening ? .red : .accentColor)
        .controlSize(.extraLarge)
        .disabled(session.isLoading)
        .keyboardShortcut(.defaultAction)
    }

    @ViewBuilder private var statusDetails: some View {
        switch session.state {
        case .loading(let what, let progress):
            ProgressView(value: progress > 0 && progress < 1 ? progress : nil) {
                Text(verbatim: what).font(.caption).foregroundStyle(.secondary)
            }
            .progressViewStyle(.linear)
        case .failed(let message):
            Label { Text(verbatim: message) } icon: { Image(systemName: "exclamationmark.triangle.fill") }
                .font(.callout)
                .foregroundStyle(.orange)
        default:
            EmptyView()
        }
    }

    private var footer: some View {
        HStack {
            Label("Todo se procesa en tu Mac", systemImage: "lock.fill")
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer()
            Button("Salir") { NSApp.terminate(nil) }
                .buttonStyle(.glass)
                .controlSize(.small)
                .keyboardShortcut("q")
        }
    }
}

/// App icon, name, live status and the settings button.
struct MenuHeader: View {
    @Environment(WindowRouter.self) private var router

    var body: some View {
        HStack(spacing: 12) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 40, height: 40)
            VStack(alignment: .leading, spacing: 3) {
                Text(verbatim: "Subtitula").font(.headline)
                StatusPill()
            }
            Spacer()
            Button(action: router.openSettings) {
                Image(systemName: "gearshape")
                    .font(.system(size: 14, weight: .medium))
                    .frame(width: 22, height: 22)
            }
            .buttonStyle(.glass)
            .buttonBorderShape(.circle)
            .help(Text("Ajustes"))
        }
    }
}

/// Colored dot + state text.
struct StatusPill: View {
    @Environment(CaptioningSession.self) private var session

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "circle.fill")
                .font(.system(size: 7))
                .foregroundStyle(color)
                .symbolEffect(.pulse, isActive: session.isListening)
            Text(verbatim: session.statusText)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }

    private var color: Color {
        switch session.state {
        case .listening: .red
        case .ready: .green
        case .loading: .orange
        case .failed: .yellow
        case .idle: .gray
        }
    }
}
