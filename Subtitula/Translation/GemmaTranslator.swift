import SubtitulaCore
import Foundation
import HuggingFace
import MLX
import MLXHuggingFace
import MLXLLM
import MLXLMCommon
import Tokenizers

/// Translation with Google's TranslateGemma 4B (MLX, 4-bit, GPU). Loads on first use if needed.
actor GemmaTranslator: Translator {
    static let modelID = "mlx-community/translategemma-4b-it-4bit"

    private var container: ModelContainer?
    /// The load in flight, shared by concurrent callers so the 2 GB model is never loaded twice.
    private var loading: Task<Void, any Error>?

    var isLoaded: Bool { container != nil }

    func load(progress: @escaping @Sendable (Double) -> Void = { _ in }) async throws {
        if container != nil { return }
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
        container = try await LLMModelFactory.shared.loadContainer(
            from: #hubDownloader(),
            using: #huggingFaceTokenizerLoader(),
            configuration: ModelConfiguration(id: Self.modelID, extraEOSTokens: ["<end_of_turn>"]),
            progress: .download { progress($0.fractionCompleted) }
        )
        Log.models.notice("TranslateGemma loaded")
    }

    func translate(_ text: String, from source: String, to target: String) async throws -> String {
        try await load()
        guard let container else { return text }
        let prompt = Self.prompt(text: text, source: source, target: target)
        return try await container.perform { context in
            let tokens = context.tokenizer.encode(text: prompt, addSpecialTokens: true)
            let input = LMInput(text: .init(tokens: MLXArray(tokens)))
            var output = ""
            for await event in try generate(
                input: input, parameters: GenerateParameters(maxTokens: 300, temperature: 0), context: context)
            {
                if case .chunk(let piece) = event { output += piece }
            }
            return output
                .replacingOccurrences(of: "<end_of_turn>", with: "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
        }
    }

    /// Mirrors the model's chat_template.jinja for a text item (BOS is added by the tokenizer).
    static func prompt(text: String, source: String, target: String) -> String {
        let s = languageName(source)
        let t = languageName(target)
        return "<start_of_turn>user\nYou are a professional \(s) (\(source)) to \(t) (\(target)) translator. "
            + "Your goal is to accurately convey the meaning and nuances of the original \(s) text while adhering to "
            + "\(t) grammar, vocabulary, and cultural sensitivities.\n"
            + "Produce only the \(t) translation, without any additional explanations or commentary. "
            + "Please translate the following \(s) text into \(t):\n\n\n"
            + text.trimmingCharacters(in: .whitespacesAndNewlines)
            + "<end_of_turn>\n<start_of_turn>model\n"
    }

    static func languageName(_ code: String) -> String {
        Locale(identifier: "en_US").localizedString(forLanguageCode: code) ?? code
    }
}
