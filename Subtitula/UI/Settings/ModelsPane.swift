import AppKit
import SubtitulaCore
import SwiftUI
import Translation

struct ModelsPane: View {
    @Environment(CaptioningSession.self) private var session
    @Environment(Preferences.self) private var preferences
    @State private var whisperSize: Int64?
    @State private var gemmaSize: Int64?

    var body: some View {
        @Bindable var preferences = preferences
        Form {
            Section("Traducción") {
                Picker(selection: $preferences.general.engine) {
                    ForEach(TranslationEngine.allCases) { Text($0.title).tag($0) }
                } label: {
                    Text("Motor de traducción")
                    Text(preferences.general.engine.detail)
                }
                .pickerStyle(.radioGroup)
            }

            if preferences.general.engine == .apple {
                Section {
                    AppleLanguagesList()
                } header: {
                    Text("Idiomas de Apple")
                } footer: {
                    Text("Si un idioma no está descargado, Subtitula usa TranslateGemma para ese idioma.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Section {
                ModelRow(
                    symbol: "waveform", color: .blue, name: "Whisper large-v3-turbo",
                    detail: "Voz a texto · 99 idiomas · OpenAI (MIT)", size: whisperSize, loaded: session.isModelReady)
                ModelRow(
                    symbol: "character.bubble.fill", color: .orange, name: "TranslateGemma 4B",
                    detail: "Traducción · 55 idiomas · Google (Gemma)", size: gemmaSize, loaded: session.isGemmaLoaded)
            } header: {
                Text("Modelos locales")
            } footer: {
                Label("Todo corre en tu Mac con el Neural Engine y la GPU. El audio nunca sale del equipo.",
                      systemImage: "lock.fill")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Section {
                LabeledContent("Ubicación") {
                    Button("Mostrar en Finder") {
                        NSWorkspace.shared.activateFileViewerSelecting([AppPaths.modelsDirectory, AppPaths.gemmaDirectory])
                    }
                }
                LabeledContent("Registro") {
                    Button("Abrir Consola") {
                        NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Applications/Utilities/Console.app"))
                    }
                }
            }
        }
        .formStyle(.grouped)
        .task {
            whisperSize = await AppPaths.size(of: AppPaths.modelsDirectory)
            gemmaSize = await AppPaths.size(of: AppPaths.gemmaDirectory)
            await session.refreshModelStatus()
        }
    }
}

struct ModelRow: View {
    let symbol: String
    let color: Color
    let name: String
    let detail: LocalizedStringKey
    let size: Int64?
    let loaded: Bool

    var body: some View {
        HStack(spacing: 12) {
            SettingsIcon(symbol: symbol, color: color).scaleEffect(1.3).frame(width: 30, height: 30)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: name).font(.body.weight(.medium))
                Text(detail).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Label(loaded ? "Cargado" : "En disco", systemImage: loaded ? "checkmark.circle.fill" : "internaldrive")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(loaded ? .green : .secondary)
                Text(verbatim: size.map { ByteCountFormatter.string(fromByteCount: $0, countStyle: .file) } ?? "…")
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

/// Status of each Apple language pack (to Spanish) with a download button.
struct AppleLanguagesList: View {
    @Environment(CaptioningSession.self) private var session
    @State private var statuses: [String: LanguageAvailability.Status] = [:]
    @State private var download: TranslationSession.Configuration?

    var body: some View {
        ForEach(SpokenLanguage.spoken) { language in
            LabeledContent {
                switch statuses[language.code] {
                case .installed:
                    Label("Descargado", systemImage: "checkmark.circle.fill").foregroundStyle(.green)
                case .supported:
                    Button("Descargar") {
                        download = TranslationSession.Configuration(
                            source: Locale.Language(identifier: language.code),
                            target: Locale.Language(identifier: SpokenLanguage.target))
                    }
                case .unsupported:
                    Text("No disponible").foregroundStyle(.secondary)
                default:
                    ProgressView().controlSize(.small)
                }
            } label: {
                Text(language.name)
            }
        }
        .task { await refresh() }
        // Presents the system download sheet for the chosen language pack.
        .translationTask(download) { session in
            // The system hands this session to this closure only; nothing else uses it.
            nonisolated(unsafe) let exclusive = session
            try? await exclusive.prepareTranslation()
            await self.session.appleLanguagesChanged()
            await refresh()
        }
    }

    private func refresh() async {
        for language in SpokenLanguage.spoken {
            statuses[language.code] = await AppleTranslator.status(from: language.code)
        }
    }
}
