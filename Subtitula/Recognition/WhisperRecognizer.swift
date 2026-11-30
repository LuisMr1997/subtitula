import SubtitulaCore
import Foundation
import WhisperKit

/// Speech recognition with Whisper large-v3-turbo (WhisperKit, Core ML on the Neural Engine).
actor WhisperRecognizer: SpeechRecognizer {
    static let variant = "openai_whisper-large-v3-v20240930_turbo"

    private var kit: WhisperKit?
    /// The load in flight, shared by concurrent callers so the model is never downloaded twice.
    private var loading: Task<Void, any Error>?

    var isLoaded: Bool { kit != nil }

    /// Downloads (first run) and loads the model. `progress` receives 0...1 while downloading.
    func load(progress: @escaping @Sendable (Double) -> Void) async throws {
        if kit != nil { return }
        let task = loading ?? Task { try await self.performLoad(progress: progress) }
        loading = task
        do {
            try await task.value
        } catch {
            loading = nil   // allow a retry
            throw error
        }
    }

    private func performLoad(progress: @escaping @Sendable (Double) -> Void) async throws {
        let folder = try await WhisperKit.download(
            variant: Self.variant,
            downloadBase: AppPaths.modelsDirectory,
            progressCallback: { progress($0.fractionCompleted) }
        )
        kit = try await WhisperKit(WhisperKitConfig(
            modelFolder: folder.path, verbose: false, logLevel: .error, prewarm: false, load: true, download: false))
        Log.models.notice("Whisper loaded")
    }

    func transcribe(_ audio: [Float], language: String?) async throws -> Transcript? {
        guard let kit else { return nil }
        let options = DecodingOptions(
            task: .transcribe,
            language: language,
            temperature: 0,
            temperatureFallbackCount: 2,
            usePrefillPrompt: true,
            detectLanguage: language == nil,
            skipSpecialTokens: true,
            withoutTimestamps: true,
            noSpeechThreshold: 0.6
        )
        let results = try await kit.transcribe(audioArray: audio, decodeOptions: options)
        let text = results.flatMap(\.segments)
            .filter { $0.noSpeechProb < 0.6 }
            .map(\.text)
            .joined(separator: " ")
            .replacingOccurrences(of: #"<\|[^|]*\|>"#, with: "", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !Self.isHallucination(text) else { return nil }
        return Transcript(text: text, language: results.first?.language ?? language ?? "en")
    }

    /// Phrases Whisper invents on silence or music.
    static func isHallucination(_ text: String) -> Bool {
        let t = text.lowercased().trimmingCharacters(in: .punctuationCharacters.union(.whitespaces))
        let known: Set = [
            "thank you", "thanks for watching", "thank you for watching", "you", "bye",
            "subtítulos realizados por la comunidad de amara.org", "gracias", "music", "[music]", "(music)", "♪", "...",
        ]
        return t.isEmpty || known.contains(t) || t.allSatisfy { "♪.… ".contains($0) }
    }
}
