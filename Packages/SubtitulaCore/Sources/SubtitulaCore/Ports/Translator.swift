import Foundation

/// Port: text translation.
public protocol Translator: Sendable {
    func translate(_ text: String, from source: String, to target: String) async throws -> String
}

public enum TranslatorError: Error, Equatable {
    /// The engine cannot translate this language pair right now (e.g. language pack not installed).
    case languageUnavailable(source: String, target: String)
}

/// Uses `primary`; when it reports the language as unavailable, uses `fallback`.
public struct FallbackTranslator: Translator {
    private let primary: any Translator
    private let fallback: any Translator

    public init(primary: any Translator, fallback: any Translator) {
        self.primary = primary
        self.fallback = fallback
    }

    public func translate(_ text: String, from source: String, to target: String) async throws -> String {
        do {
            return try await primary.translate(text, from: source, to: target)
        } catch TranslatorError.languageUnavailable {
            Log.pipeline.info("primary translator lacks \(source, privacy: .public); using fallback")
            return try await fallback.translate(text, from: source, to: target)
        }
    }
}
