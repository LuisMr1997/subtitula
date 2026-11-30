import SubtitulaCore
import SwiftUI

struct AppearancePane: View {
    @Environment(Preferences.self) private var preferences

    var body: some View {
        @Bindable var preferences = preferences
        Form {
            Section {
                BarPreview()
                PresetPicker()
            }
            Section("Material") {
                Picker("Superficie", selection: $preferences.bar.material) {
                    ForEach(BarMaterial.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                Picker("Tono", selection: $preferences.bar.tone) {
                    ForEach(BarTone.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                if preferences.bar.material == .solid {
                    ColorPicker("Color de fondo", selection: $preferences.bar.backgroundHex.hexColor, supportsOpacity: false)
                    PreciseSlider(
                        title: "Opacidad", value: $preferences.bar.backgroundOpacity, range: 0.2...1, step: 0.05,
                        unit: "%", display: percent)
                } else {
                    ColorPicker("Tinte", selection: $preferences.bar.backgroundHex.hexColor, supportsOpacity: false)
                    PreciseSlider(
                        title: "Intensidad del tinte", value: $preferences.bar.tintStrength, range: 0...0.8,
                        step: 0.05, unit: "%", display: percent)
                }
                PreciseSlider(title: "Esquinas", value: $preferences.bar.cornerRadius, range: 0...40, step: 1, unit: "pt")
            }
            Section("Texto") {
                PreciseSlider(title: "Tamaño", value: $preferences.bar.fontSize, range: 12...64, step: 1, unit: "pt")
                Toggle("Negrita", isOn: $preferences.bar.bold)
                Toggle("Color automático según el tono", isOn: $preferences.bar.autoTextColor)
                if !preferences.bar.autoTextColor {
                    ColorPicker("Color del texto", selection: $preferences.bar.textHex.hexColor, supportsOpacity: false)
                }
            }
            Section {
                HStack {
                    Spacer()
                    Button("Restablecer apariencia") { preferences.resetAppearance() }
                }
            }
        }
        .formStyle(.grouped)
    }
}

/// One-click looks.
struct PresetPicker: View {
    @Environment(Preferences.self) private var preferences

    var body: some View {
        HStack(spacing: 8) {
            Text("Estilos rápidos").foregroundStyle(.secondary)
            Spacer()
            Button("Glass oscuro") {
                apply { $0.material = .glass; $0.tone = .dark; $0.autoTextColor = true; $0.backgroundHex = "#000000"; $0.tintStrength = 0.2 }
            }
            Button("Glass claro") {
                apply { $0.material = .glass; $0.tone = .light; $0.autoTextColor = true; $0.backgroundHex = "#FFFFFF"; $0.tintStrength = 0.1 }
            }
            Button("Cine") {
                apply { $0.material = .solid; $0.tone = .dark; $0.autoTextColor = false; $0.textHex = "#FFE45C"; $0.backgroundHex = "#000000"; $0.backgroundOpacity = 0.85 }
            }
            Button("Contraste") {
                apply { $0.material = .solid; $0.tone = .dark; $0.autoTextColor = false; $0.textHex = "#FFFFFF"; $0.backgroundHex = "#000000"; $0.backgroundOpacity = 1 }
            }
        }
        .buttonStyle(.glass)
        .controlSize(.small)
    }

    private func apply(_ change: (inout BarSettings) -> Void) {
        change(&preferences.bar)
    }
}

/// Live preview of the bar over a colorful sample so the glass has something to refract.
struct BarPreview: View {
    @Environment(Preferences.self) private var preferences
    @Environment(\.colorScheme) private var systemScheme

    var body: some View {
        let bar = preferences.bar
        ZStack {
            LinearGradient(colors: [.indigo, .teal, .orange.opacity(0.8)], startPoint: .topLeading, endPoint: .bottomTrailing)
            Circle().fill(.white.opacity(0.35)).frame(width: 120).offset(x: -150, y: -20)
            Circle().fill(.pink.opacity(0.6)).frame(width: 90).offset(x: 170, y: 30)
            CaptionBarView(isPreview: true)
                .frame(height: bar.barHeight)
                .padding(.horizontal, 24)
                .environment(\.colorScheme, bar.tone.colorScheme ?? systemScheme)
                .allowsHitTesting(false)
        }
        .frame(height: max(150, bar.barHeight + 48))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .listRowInsets(EdgeInsets())
    }
}
