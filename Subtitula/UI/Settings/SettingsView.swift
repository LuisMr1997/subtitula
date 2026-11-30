import SwiftUI

/// Settings window: sidebar navigation like System Settings. Every change applies live.
struct SettingsView: View {
    @Environment(WindowRouter.self) private var router
    @AppStorage("settingsPane") private var pane: SettingsPane = .general

    var body: some View {
        NavigationSplitView {
            List(SettingsPane.allCases, selection: $pane) { pane in
                Label {
                    Text(pane.title)
                } icon: {
                    SettingsIcon(symbol: pane.symbol, color: pane.color)
                }
                .tag(pane)
            }
            .navigationSplitViewColumnWidth(min: 190, ideal: 200, max: 240)
        } detail: {
            Group {
                switch pane {
                case .general: GeneralPane()
                case .reading: ReadingPane()
                case .appearance: AppearancePane()
                case .layout: LayoutPane()
                case .models: ModelsPane()
                case .about: AboutPane()
                }
            }
            .navigationTitle(Text(pane.title))
        }
        .frame(minWidth: 760, minHeight: 560)
        .onAppear {
            router.previewing = true
            router.barVisible = true
        }
        .onDisappear { router.previewing = false }
    }
}

enum SettingsPane: String, CaseIterable, Identifiable {
    case general, reading, appearance, layout, models, about
    var id: String { rawValue }

    var title: LocalizedStringResource {
        switch self {
        case .general: "General"
        case .reading: "Lectura"
        case .appearance: "Apariencia"
        case .layout: "Tamaño y posición"
        case .models: "Modelos"
        case .about: "Acerca de"
        }
    }

    var symbol: String {
        switch self {
        case .general: "gearshape.fill"
        case .reading: "text.bubble.fill"
        case .appearance: "paintbrush.fill"
        case .layout: "rectangle.and.arrow.up.right.and.arrow.down.left"
        case .models: "cpu.fill"
        case .about: "info.circle.fill"
        }
    }

    var color: Color {
        switch self {
        case .general: .gray
        case .reading: .blue
        case .appearance: .purple
        case .layout: .orange
        case .models: .green
        case .about: .indigo
        }
    }
}
