import AppKit
import SubtitulaCore
import SwiftUI

struct LayoutPane: View {
    @Environment(Preferences.self) private var preferences
    @Environment(WindowRouter.self) private var router

    var body: some View {
        @Bindable var preferences = preferences
        Form {
            Section("Tamaño") {
                PreciseSlider(title: "Ancho", value: $preferences.bar.width, range: 360...maxWidth, step: 10, unit: "pt")
                PreciseSlider(title: "Tamaño de fuente", value: $preferences.bar.fontSize, range: 12...64, step: 1, unit: "pt")
                LabeledContent("Alto") {
                    Text("\(Int(preferences.bar.barHeight)) pt · se ajusta a la fuente").foregroundStyle(.secondary)
                }
            }
            Section("Posición") {
                Picker("Ubicación", selection: $preferences.bar.anchor) {
                    ForEach(BarAnchor.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                if preferences.bar.anchor == .free {
                    LabeledContent("Arrastra la barra para moverla") {
                        Button("Centrar horizontalmente", action: router.centerBar)
                    }
                }
            }
            Section("Interacción") {
                Toggle(isOn: $preferences.bar.clickThrough) {
                    Text("Fijar barra")
                    Text("Los clics atraviesan la barra, útil sobre Teams o videos. Se desactiva desde el menú.")
                }
            }
        }
        .formStyle(.grouped)
    }

    private var maxWidth: Double { Double(NSScreen.main?.visibleFrame.width ?? 1600) - 16 }
}
