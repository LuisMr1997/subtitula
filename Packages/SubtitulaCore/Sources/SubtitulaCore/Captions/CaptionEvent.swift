import Foundation

/// Events the pipeline sends to the UI.
public enum CaptionEvent: Equatable, Sendable {
    /// Translated piece of committed text. Append-only: it never changes once sent.
    case fragment(CaptionFragment)
    /// Someone started/stopped talking (drives the indicator, no text).
    case speaking(Bool)
}

public struct CaptionFragment: Equatable, Sendable {
    public let original: String
    public let translation: String
    public let language: String
    public let startsSentence: Bool
    public let endsSentence: Bool

    public init(original: String, translation: String, language: String, startsSentence: Bool, endsSentence: Bool) {
        self.original = original
        self.translation = translation
        self.language = language
        self.startsSentence = startsSentence
        self.endsSentence = endsSentence
    }
}
