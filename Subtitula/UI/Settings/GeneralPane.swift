import SubtitulaCore
import SwiftUI

struct GeneralPane: View {
    @Environment(CaptioningSession.self) private var session
    @Environment(Preferences.self) private var preferences
    @Environment(SystemIntegration.self) private var system

    var body: some View {
        @Bindable var preferences = preferences
        @Bindable var system = system
        Form {
            Section("Audio") {
                Picker("Escuchar", selection: $preferences.general.sourceID) {
                    ForEach(session.sources) { source in
                        Label { Text(verbatim: source.name) } icon: { SourceIcon(source: source) }
                            .tag(source.id)
                    }
                }
                Picker("Idioma original", selection: $preferences.general.language) {
                    ForEach(SpokenLanguage.all) { Text($0.name).tag($0.code) }
                }
                LabeledContent("Traducir a") { Text("Español") }
            }
            Section("Acceso") {
                Toggle(isOn: $preferences.general.showInDock) {
                    Text("Mostrar en el Dock")
                    Text("Al abrir Subtitula desde el Escritorio, Launchpad o el Dock se abren los Ajustes.")
                }
                LabeledContent("Acceso directo") {
                    Button("Crear en el Escritorio", action: system.createDesktopAlias)
                }
            }
            Section("Inicio") {
                Toggle(isOn: $system.launchAtLogin) {
                    Text("Abrir Subtitula al iniciar sesión")
                    if system.launchAtLoginNeedsApproval {
                        Text("Actívalo en Ajustes del Sistema › General › Ítems de inicio.")
                    }
                }
                Toggle("Empezar a traducir al abrir la app", isOn: $preferences.general.autoStart)
            }
        }
        .formStyle(.grouped)
        .onAppear { session.refreshSources() }
    }
}
