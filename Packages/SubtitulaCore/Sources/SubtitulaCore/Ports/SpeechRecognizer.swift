import Foundation

/// Text recognized in one piece of audio.
public struct Transcript: Equatable, Sendable {
    public let text: String
    /// ISO 639-1 code of the spoken language, e.g. "en".
    public let language: String

    public init(text: String, language: String) {
        self.text = text
        self.language = language
    }
}

/// Port: speech to text on 16 kHz mono Float32 audio.
public protocol SpeechRecognizer: Sendable {
    /// Returns nil when the audio holds no usable speech. `language` nil = auto-detect.
    func transcribe(_ audio: [Float], language: String?) async throws -> Transcript?
}
