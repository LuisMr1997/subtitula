import Foundation

/// Spoken languages offered in the UI. Captions are always translated to Spanish.
public struct SpokenLanguage: Identifiable, Hashable, Sendable {
    public let code: String
    public let name: LocalizedStringResource
    public var id: String { code }

    public static let autoCode = "auto"
    public static let target = "es"

    public static let all: [SpokenLanguage] = [
        SpokenLanguage(code: autoCode, name: "Detectar automáticamente"),
        SpokenLanguage(code: "en", name: "Inglés"),
        SpokenLanguage(code: "pt", name: "Portugués"),
        SpokenLanguage(code: "fr", name: "Francés"),
        SpokenLanguage(code: "de", name: "Alemán"),
        SpokenLanguage(code: "it", name: "Italiano"),
        SpokenLanguage(code: "zh", name: "Chino"),
        SpokenLanguage(code: "ja", name: "Japonés"),
        SpokenLanguage(code: "ko", name: "Coreano"),
        SpokenLanguage(code: "ru", name: "Ruso"),
    ]

    /// Concrete languages (without "auto").
    public static var spoken: [SpokenLanguage] { all.filter { $0.code != autoCode } }

    public static func == (a: SpokenLanguage, b: SpokenLanguage) -> Bool { a.code == b.code }
    public func hash(into hasher: inout Hasher) { hasher.combine(code) }
}
