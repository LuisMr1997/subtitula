import Foundation

/// Audio -> segmenter -> speech recognizer (streaming LocalAgreement) -> translator.
/// Recognition and translation run in separate loops so they overlap (Neural Engine vs GPU).
public actor CaptionPipeline {
    public enum Mode: Sendable {
        /// Words appear as soon as they are confirmed (~2-3 s), in short append-only fragments.
        case conversation
        /// One translation per finished utterance: more context, more delay.
        case sentences
    }

    private let recognizer: any SpeechRecognizer
    private var translator: any Translator
    private let onEvent: @Sendable (CaptionEvent) -> Void

    private var mode: Mode
    private var forcedLanguage: String?
    private var segmenter = SpeechSegmenter()
    private var committer = StreamingCommitter()
    private var closedUtterances: [[Float]] = []
    private var recognitionLoop: Task<Void, Never>?
    private var translationQueue: [(fragment: SourceFragment, language: String)] = []
    private var translationLoop: Task<Void, Never>?
    private var lastPassLength = 0
    private var detectedLanguage: String?
    private var wasSpeaking = false

    /// New streaming pass after this much new speech (0.5 s).
    static let passInterval = 8_000

    public init(
        recognizer: any SpeechRecognizer, translator: any Translator, mode: Mode = .conversation,
        forcedLanguage: String? = nil, onEvent: @escaping @Sendable (CaptionEvent) -> Void
    ) {
        self.recognizer = recognizer
        self.translator = translator
        self.mode = mode
        self.forcedLanguage = forcedLanguage
        self.onEvent = onEvent
    }

    public func setForcedLanguage(_ code: String?) { forcedLanguage = code }
    public func setMode(_ mode: Mode) { self.mode = mode }
    public func setTranslator(_ translator: any Translator) { self.translator = translator }

    /// Feeds 16 kHz mono samples in capture order.
    public func ingest(_ samples: [Float]) {
        let closed = segmenter.append(samples)
        if segmenter.isSpeaking != wasSpeaking {
            wasSpeaking = segmenter.isSpeaking
            onEvent(.speaking(wasSpeaking))
        }
        if !closed.isEmpty {
            closedUtterances.append(contentsOf: closed)
            lastPassLength = 0
        }
        startRecognitionLoop()
    }

    /// Closes the open utterance and waits until everything queued has been emitted.
    public func finish() async {
        if let tail = segmenter.flush() { closedUtterances.append(tail) }
        startRecognitionLoop()
        await recognitionLoop?.value
        await translationLoop?.value
    }

    // MARK: - Recognition

    private func startRecognitionLoop() {
        guard recognitionLoop == nil else { return }
        recognitionLoop = Task { await self.recognize() }
    }

    private func recognize() async {
        while true {
            if !closedUtterances.isEmpty {
                await finalPass(closedUtterances.removeFirst())
                continue
            }
            if mode == .conversation, let speech = segmenter.activeSpeech,
               speech.count - lastPassLength >= Self.passInterval {
                lastPassLength = speech.count
                await streamingPass(speech)
                continue
            }
            recognitionLoop = nil
            return
        }
    }

    private func streamingPass(_ audio: [Float]) async {
        do {
            let start = ContinuousClock.now
            guard let transcript = try await recognizer.transcribe(audio, language: forcedLanguage ?? detectedLanguage)
            else { return }
            if detectedLanguage == nil { detectedLanguage = transcript.language }
            let fragments = committer.hypothesis(transcript.text)
            Log.pipeline.debug("pass \(Double(audio.count) / 16_000, format: .fixed(precision: 1)) s audio in \(ContinuousClock.now - start) -> \(fragments.count) fragments")
            enqueue(fragments, language: transcript.language)
        } catch {
            Log.pipeline.error("streaming pass failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    private func finalPass(_ audio: [Float]) async {
        do {
            let start = ContinuousClock.now
            guard let transcript = try await recognizer.transcribe(audio, language: forcedLanguage) else {
                _ = committer.finalize("")
                return
            }
            detectedLanguage = transcript.language
            let fragments = mode == .conversation
                ? committer.finalize(transcript.text)
                : [SourceFragment(text: transcript.text, startsSentence: true, endsSentence: true)]
            Log.pipeline.debug("final \(Double(audio.count) / 16_000, format: .fixed(precision: 1)) s audio in \(ContinuousClock.now - start) -> \(fragments.count) fragments")
            enqueue(fragments, language: transcript.language)
        } catch {
            Log.pipeline.error("final pass failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    // MARK: - Translation

    private func enqueue(_ fragments: [SourceFragment], language: String) {
        guard !fragments.isEmpty else { return }
        translationQueue += fragments.map { ($0, language) }
        guard translationLoop == nil else { return }
        translationLoop = Task { await self.translateQueued() }
    }

    private func translateQueued() async {
        while !translationQueue.isEmpty {
            // Everything waiting goes in one call: a queue would add a full translation per piece.
            let language = translationQueue[0].language
            let batch = translationQueue.prefix { $0.language == language }.map(\.fragment)
            translationQueue.removeFirst(batch.count)
            let fragment = SourceFragment(
                text: batch.map(\.text).joined(separator: " "),
                startsSentence: batch[0].startsSentence, endsSentence: batch[batch.count - 1].endsSentence)
            do {
                let raw = language.hasPrefix(SpokenLanguage.target)
                    ? fragment.text
                    : try await translator.translate(fragment.text, from: language, to: SpokenLanguage.target)
                let text = FragmentFormatter.clean(
                    raw, startsSentence: fragment.startsSentence, endsSentence: fragment.endsSentence)
                onEvent(.fragment(CaptionFragment(
                    original: fragment.text, translation: text, language: language,
                    startsSentence: fragment.startsSentence, endsSentence: fragment.endsSentence)))
            } catch {
                Log.pipeline.error("translation failed: \(error.localizedDescription, privacy: .public)")
            }
        }
        translationLoop = nil
    }
}
