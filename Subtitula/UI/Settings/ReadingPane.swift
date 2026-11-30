import SubtitulaCore
import SwiftUI

struct ReadingPane: View {
    @Environment(Preferences.self) private var preferences

    var body: some View {
        @Bindable var preferences = preferences
        Form {
            Section {
                BarPreview()
            }
            Section("Estilo") {
                Picker("Formato", selection: $preferences.bar.style) {
                    ForEach(BarStyle.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                if preferences.bar.style == .marquee {
                    PreciseSlider(
                        title: "Velocidad base", value: $preferences.bar.marqueeSpeed, range: 30...200, step: 5,
                        unit: "pt/s")
                }
            }
            Section("Texto") {
                Picker(selection: $preferences.general.pace) {
                    ForEach(ReadingPace.allCases) { Text($0.title).tag($0) }
                } label: {
                    Text("Ritmo")
                    Text(preferences.general.pace.detail)
                }
                .pickerStyle(.segmented)
                Toggle(isOn: $preferences.bar.showOriginal) {
                    Text("Mostrar idioma y texto original")
                    Text("Debajo de cada traducción, en modo Subtítulos.")
                }
                .disabled(preferences.bar.style == .marquee)
            }
        }
        .formStyle(.grouped)
    }
}
