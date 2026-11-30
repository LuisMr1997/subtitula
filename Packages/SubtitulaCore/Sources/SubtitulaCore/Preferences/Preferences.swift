import Foundation
import Observation

// MARK: - Option types

public enum BarStyle: String, Codable, CaseIterable, Identifiable, Sendable {
    case subtitles, marquee
    public var id: String { rawValue }
    public var title: LocalizedStringResource {
        self == .subtitles ? "Subtítulos (2 líneas)" : "Marquesina (1 línea)"
    }
}

public enum BarAnchor: String, Codable, CaseIterable, Identifiable, Sendable {
    case bottom, top, free
    public var id: String { rawValue }
    public var title: LocalizedStringResource {
        switch self {
        case .bottom: "Abajo"
        case .top: "Arriba"
        case .free: "Libre (arrastrar)"
        }
    }
}

/// Surface of the bar: Liquid Glass (regular / clear) or a solid color.
public enum BarMaterial: String, Codable, CaseIterable, Identifiable, Sendable {
    case glass, clearGlass, solid
    public var id: String { rawValue }
    public var title: LocalizedStringResource {
        switch self {
        case .glass: "Liquid Glass"
        case .clearGlass: "Glass transparente"
        case .solid: "Sólido"
        }
    }
}

/// Light/dark rendering of the glass and of the automatic text color.
public enum BarTone: String, Codable, CaseIterable, Identifiable, Sendable {
    case dark, light, system
    public var id: String { rawValue }
    public var title: LocalizedStringResource {
        switch self {
        case .dark: "Oscuro"
        case .light: "Claro"
        case .system: "Sistema"
        }
    }
}

public enum ReadingPace: String, Codable, CaseIterable, Identifiable, Sendable {
    case conversation, sentences
    public var id: String { rawValue }
    public var title: LocalizedStringResource { self == .conversation ? "Conversación" : "Frases completas" }
    public var detail: LocalizedStringResource {
        self == .conversation
            ? "Las palabras aparecen ~2–3 s después de dichas y nunca cambian."
            : "Espera a que termine cada frase: más contexto, más retraso."
    }
}

public enum TranslationEngine: String, Codable, CaseIterable, Identifiable, Sendable {
    case apple, gemma
    public var id: String { rawValue }
    public var title: LocalizedStringResource { self == .apple ? "Apple (rápido)" : "TranslateGemma (más natural)" }
    public var detail: LocalizedStringResource {
        self == .apple
            ? "~0,1 s por frase. Ideal para seguir conversaciones."
            : "~1 s por frase y 2,2 GB de memoria. Traducciones más naturales."
    }
}

public struct BarPoint: Codable, Equatable, Sendable {
    public var x: Double
    public var y: Double
    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }
}

// MARK: - Settings

/// Look and placement of the floating caption bar.
public struct BarSettings: Codable, Equatable, Sendable {
    public var style = BarStyle.subtitles
    public var material = BarMaterial.glass
    public var tone = BarTone.dark
    public var fontSize = 24.0
    public var bold = true
    /// Text color follows the tone (white on dark glass, black on light glass).
    public var autoTextColor = true
    public var textHex = "#FFFFFF"
    /// Solid: background color. Glass: tint color.
    public var backgroundHex = "#000000"
    public var backgroundOpacity = 0.75
    public var tintStrength = 0.2
    public var cornerRadius = 22.0
    public var width = 960.0
    public var anchor = BarAnchor.bottom
    /// Bottom-left corner when `anchor == .free` (screen coordinates).
    public var freeOrigin: BarPoint?
    public var showOriginal = false
    /// Clicks pass through the bar.
    public var clickThrough = false
    /// Base reading speed of the marquee in points per second (it speeds up to catch up).
    public var marqueeSpeed = 70.0

    public init() {}

    /// Height that fits the content for the current style and font size.
    public var barHeight: Double {
        switch style {
        case .marquee:
            return (fontSize * 1.35 + 24).rounded()
        case .subtitles:
            var h = 30 + fontSize * 0.7 * 1.25 + 6 + fontSize * 1.22 * 2
            if showOriginal { h += 6 + fontSize * 0.55 * 1.3 }
            return h.rounded()
        }
    }

    // Missing keys, unknown values (e.g. after a downgrade) or wrong types fall back to the default
    // for that field only, so one bad value never wipes the rest of the settings.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = BarSettings()
        style = (try? c.decodeIfPresent(BarStyle.self, forKey: .style)).flatMap { $0 } ?? d.style
        material = (try? c.decodeIfPresent(BarMaterial.self, forKey: .material)).flatMap { $0 } ?? d.material
        tone = (try? c.decodeIfPresent(BarTone.self, forKey: .tone)).flatMap { $0 } ?? d.tone
        fontSize = (try? c.decodeIfPresent(Double.self, forKey: .fontSize)).flatMap { $0 } ?? d.fontSize
        bold = (try? c.decodeIfPresent(Bool.self, forKey: .bold)).flatMap { $0 } ?? d.bold
        autoTextColor = (try? c.decodeIfPresent(Bool.self, forKey: .autoTextColor)).flatMap { $0 } ?? d.autoTextColor
        textHex = (try? c.decodeIfPresent(String.self, forKey: .textHex)).flatMap { $0 } ?? d.textHex
        backgroundHex = (try? c.decodeIfPresent(String.self, forKey: .backgroundHex)).flatMap { $0 } ?? d.backgroundHex
        backgroundOpacity = (try? c.decodeIfPresent(Double.self, forKey: .backgroundOpacity)).flatMap { $0 } ?? d.backgroundOpacity
        tintStrength = (try? c.decodeIfPresent(Double.self, forKey: .tintStrength)).flatMap { $0 } ?? d.tintStrength
        cornerRadius = (try? c.decodeIfPresent(Double.self, forKey: .cornerRadius)).flatMap { $0 } ?? d.cornerRadius
        width = (try? c.decodeIfPresent(Double.self, forKey: .width)).flatMap { $0 } ?? d.width
        anchor = (try? c.decodeIfPresent(BarAnchor.self, forKey: .anchor)).flatMap { $0 } ?? d.anchor
        freeOrigin = (try? c.decodeIfPresent(BarPoint.self, forKey: .freeOrigin)).flatMap { $0 }
        showOriginal = (try? c.decodeIfPresent(Bool.self, forKey: .showOriginal)).flatMap { $0 } ?? d.showOriginal
        clickThrough = (try? c.decodeIfPresent(Bool.self, forKey: .clickThrough)).flatMap { $0 } ?? d.clickThrough
        marqueeSpeed = (try? c.decodeIfPresent(Double.self, forKey: .marqueeSpeed)).flatMap { $0 } ?? d.marqueeSpeed
    }
}

/// What to listen to, how to translate, and app behavior.
public struct GeneralSettings: Codable, Equatable, Sendable {
    /// "system" or the bundle id of an app.
    public var sourceID = "system"
    /// "auto" or an ISO 639-1 code.
    public var language = SpokenLanguage.autoCode
    public var engine = TranslationEngine.apple
    public var pace = ReadingPace.conversation
    public var showInDock = true
    public var autoStart = false

    public init() {}

    /// nil = auto-detect.
    public var forcedLanguage: String? { language == SpokenLanguage.autoCode ? nil : language }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = GeneralSettings()
        sourceID = (try? c.decodeIfPresent(String.self, forKey: .sourceID)).flatMap { $0 } ?? d.sourceID
        language = (try? c.decodeIfPresent(String.self, forKey: .language)).flatMap { $0 } ?? d.language
        engine = (try? c.decodeIfPresent(TranslationEngine.self, forKey: .engine)).flatMap { $0 } ?? d.engine
        pace = (try? c.decodeIfPresent(ReadingPace.self, forKey: .pace)).flatMap { $0 } ?? d.pace
        showInDock = (try? c.decodeIfPresent(Bool.self, forKey: .showInDock)).flatMap { $0 } ?? d.showInDock
        autoStart = (try? c.decodeIfPresent(Bool.self, forKey: .autoStart)).flatMap { $0 } ?? d.autoStart
    }
}

// MARK: - Store

/// Single source of truth for user settings, persisted as one JSON value in UserDefaults.
@MainActor
@Observable
public final class Preferences {
    public static let storageKey = "preferences.v1"

    public var bar: BarSettings { didSet { if bar != oldValue { save() } } }
    public var general: GeneralSettings { didSet { if general != oldValue { save() } } }

    @ObservationIgnored private let defaults: UserDefaults

    private struct Stored: Codable {
        var bar = BarSettings()
        var general = GeneralSettings()

        init() {}

        init(bar: BarSettings, general: GeneralSettings) {
            self.bar = bar
            self.general = general
        }

        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            bar = (try? c.decodeIfPresent(BarSettings.self, forKey: .bar)).flatMap { $0 } ?? BarSettings()
            general = (try? c.decodeIfPresent(GeneralSettings.self, forKey: .general)).flatMap { $0 } ?? GeneralSettings()
        }
    }

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: Self.storageKey) {
            // An unreadable blob is not overwritten here; it is replaced only when the user changes a setting.
            let stored: Stored
            do {
                stored = try JSONDecoder().decode(Stored.self, from: data)
            } catch {
                Log.app.error("unreadable settings, using defaults: \(error.localizedDescription, privacy: .public)")
                stored = Stored()
            }
            bar = stored.bar
            general = stored.general
        } else {
            let migrated = LegacySettings.migrate(from: defaults)
            bar = migrated.bar
            general = migrated.general
            save()
            LegacySettings.remove(from: defaults)
        }
    }

    /// "Restablecer apariencia": every bar setting back to its default (the last dragged position is
    /// remembered for when "Libre" is chosen again) and the conversation reading pace.
    public func resetAppearance() {
        var fresh = BarSettings()
        fresh.freeOrigin = bar.freeOrigin
        bar = fresh
        general.pace = .conversation
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(Stored(bar: bar, general: general)) else { return }
        defaults.set(data, forKey: Self.storageKey)
    }
}

/// Reads the per-key settings written by the first versions of Subtitula.
enum LegacySettings {
    static let keys = [
        "bar.style", "bar.material", "bar.tone", "bar.fontSize", "bar.bold", "bar.autoTextColor", "bar.textHex",
        "bar.backgroundHex", "bar.backgroundOpacity", "bar.tintStrength", "bar.cornerRadius", "bar.width",
        "bar.anchor", "bar.freeX", "bar.freeY", "bar.showOriginal", "bar.showProvisional", "bar.clickThrough",
        "bar.marqueeSpeed", "bar.liveMode", "sourceID", "language", "translationEngine", "showInDock",
        "autoStart", "showOriginal", "fontSize",
    ]

    static func migrate(from d: UserDefaults) -> (bar: BarSettings, general: GeneralSettings) {
        var bar = BarSettings()
        var general = GeneralSettings()
        func value<T>(_ key: String) -> T? { d.object(forKey: key) as? T }
        if let s: String = value("bar.style"), let x = BarStyle(rawValue: s) { bar.style = x }
        if let s: String = value("bar.material"), let x = BarMaterial(rawValue: s) { bar.material = x }
        if let s: String = value("bar.tone"), let x = BarTone(rawValue: s) { bar.tone = x }
        if let x: Double = value("bar.fontSize") ?? value("fontSize") { bar.fontSize = x }
        if let x: Bool = value("bar.bold") { bar.bold = x }
        if let x: Bool = value("bar.autoTextColor") { bar.autoTextColor = x }
        if let x: String = value("bar.textHex") { bar.textHex = x }
        if let x: String = value("bar.backgroundHex") { bar.backgroundHex = x }
        if let x: Double = value("bar.backgroundOpacity") { bar.backgroundOpacity = x }
        if let x: Double = value("bar.tintStrength") { bar.tintStrength = x }
        if let x: Double = value("bar.cornerRadius") { bar.cornerRadius = x }
        if let x: Double = value("bar.width") { bar.width = x }
        if let s: String = value("bar.anchor"), let x = BarAnchor(rawValue: s) { bar.anchor = x }
        if let x: Double = value("bar.freeX"), let y: Double = value("bar.freeY") { bar.freeOrigin = BarPoint(x: x, y: y) }
        if let x: Bool = value("bar.showOriginal") ?? value("showOriginal") { bar.showOriginal = x }
        if let x: Bool = value("bar.clickThrough") { bar.clickThrough = x }
        if let x: Double = value("bar.marqueeSpeed") { bar.marqueeSpeed = x }
        if let x: Bool = value("bar.liveMode") { general.pace = x ? .conversation : .sentences }
        if let x: String = value("sourceID") { general.sourceID = x }
        if let x: String = value("language") { general.language = x }
        if let s: String = value("translationEngine"), let x = TranslationEngine(rawValue: s) { general.engine = x }
        if let x: Bool = value("showInDock") { general.showInDock = x }
        if let x: Bool = value("autoStart") { general.autoStart = x }
        return (bar, general)
    }

    static func remove(from d: UserDefaults) {
        keys.forEach { d.removeObject(forKey: $0) }
    }
}
