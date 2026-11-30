import AppKit
import SubtitulaCore
import SwiftUI

extension BarSettings {
    /// nil = use the hierarchical system styles (.primary...), which adapt to the glass.
    var customTextColor: Color? { autoTextColor ? nil : Color(hex: textHex) }
    var backgroundColor: Color { Color(hex: backgroundHex).opacity(backgroundOpacity) }
    var weight: Font.Weight { bold ? .semibold : .regular }

    var glass: Glass {
        let base: Glass = material == .clearGlass ? .clear : .regular
        return tintStrength > 0.01 ? base.tint(Color(hex: backgroundHex).opacity(tintStrength)) : base
    }
}

extension BarTone {
    var colorScheme: ColorScheme? {
        switch self {
        case .dark: .dark
        case .light: .light
        case .system: nil
        }
    }

    var nsAppearance: NSAppearance? {
        switch self {
        case .dark: NSAppearance(named: .darkAqua)
        case .light: NSAppearance(named: .aqua)
        case .system: nil
        }
    }
}

extension Color {
    /// "#RRGGBB" (sRGB). Invalid input yields white.
    init(hex: String) {
        var s = hex.trimmingCharacters(in: .whitespaces)
        if s.hasPrefix("#") { s.removeFirst() }
        let n = UInt64(s, radix: 16) ?? 0xFFFFFF
        self.init(
            .sRGB, red: Double((n >> 16) & 0xFF) / 255, green: Double((n >> 8) & 0xFF) / 255,
            blue: Double(n & 0xFF) / 255, opacity: 1)
    }

    var hexString: String {
        let c = NSColor(self).usingColorSpace(.sRGB) ?? .white
        return String(
            format: "#%02X%02X%02X", Int((c.redComponent * 255).rounded()), Int((c.greenComponent * 255).rounded()),
            Int((c.blueComponent * 255).rounded()))
    }
}

extension CaptionLine {
    /// Shown in the bar while Settings is open and there are no captions yet.
    static let samples = [
        CaptionLine(
            original: "Let's review the quarterly numbers.", translation: "Revisemos las cifras trimestrales.",
            language: "en"),
        CaptionLine(
            original: "Sales grew twelve percent compared to last year.",
            translation: "Las ventas crecieron un doce por ciento en comparación con el año pasado.", language: "en"),
    ]
}
