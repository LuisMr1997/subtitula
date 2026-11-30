import SubtitulaCore
import Foundation
import Observation

/// Lifecycle of live captioning: loads the models, owns capture + pipeline, and exposes
/// the caption feed. It reads settings from `Preferences` and reacts to their changes.
@Observable
final class CaptioningSession {
    enum State: Equatable {
        case idle
        case loading(String, progress: Double)
        case ready
        case listening
        case failed(String)
    }

    private(set) var state = State.idle
    private(set) var feed = CaptionFeed()
    /// Someone is talking right now (drives the waveform indicator).
    private(set) var speaking = false
    private(set) var sources: [AudioSource] = [.system]
    private(set) var isGemmaLoaded = false

    let recognizer = WhisperRecognizer()
    let gemma = GemmaTranslator()
    let apple = AppleTranslator()

    @ObservationIgnored private let preferences: Preferences
    @ObservationIgnored private let capture = AudioTapCapture()
    @ObservationIgnored private var pipeline: CaptionPipeline?
    @ObservationIgnored private var feeder: Task<Void, Never>?
    @ObservationIgnored private var feederInput: AsyncStream<[Float]>.Continuation?
    @ObservationIgnored private var isStarting = false

    init(preferences: Preferences) {
        self.preferences = preferences
        observeChanges({ preferences.general }) { [weak self] general in self?.apply(general) }
    }

    var lines: [CaptionLine] { feed.lines }
    var isListening: Bool { state == .listening }
    var isLoading: Bool { if case .loading = state { true } else { false } }
    var isModelReady: Bool { state == .ready || state == .listening }

    var statusText: String {
        switch state {
        case .idle: String(localized: "Detenido")
        case .loading(let what, let p): p > 0 && p < 1 ? "\(what) \(Int(p * 100)) %" : what
        case .ready: String(localized: "Listo")
        case .listening: String(localized: "Escuchando: \(currentSource.name)")
        case .failed(let message): String(localized: "Error: \(message)")
        }
    }

    var placeholder: String {
        isListening ? String(localized: "Escuchando… la traducción aparecerá aquí") : statusText
    }

    private var currentSource: AudioSource {
        sources.first { $0.id == preferences.general.sourceID } ?? .system
    }

    /// Translator for the selected engine. Apple falls back to TranslateGemma for missing language packs.
    private var translator: any Translator {
        preferences.general.engine == .apple ? FallbackTranslator(primary: apple, fallback: gemma) : gemma
    }

    // MARK: - Actions

    func refreshSources() {
        let saved = preferences.general.sourceID
        sources = [.system] + AudioProcesses.list()
        if !sources.contains(where: { $0.id == saved }) && saved != AudioSource.systemID {
            // Keep the saved app selectable even if it is not running yet; it is resolved on start.
            sources.append(AudioSource(id: saved, name: saved, processObjectIDs: []))
        }
    }

    func toggle() {
        if isListening { stop() } else { Task { await start() } }
    }

    func loadModels() async throws {
        if await !recognizer.isLoaded {
            state = .loading(String(localized: "Descargando Whisper…"), progress: 0)
            try await recognizer.load { p in
                Task { @MainActor in
                    self.state = .loading(
                        p < 1 ? String(localized: "Descargando Whisper…") : String(localized: "Preparando Whisper…"),
                        progress: p)
                }
            }
        }
        if preferences.general.engine == .gemma {
            try await loadGemma()
        } else {
            await apple.prewarm(from: preferences.general.forcedLanguage ?? "en")
        }
        state = .ready
    }

    func start() async {
        guard pipeline == nil, !isStarting else { return }
        isStarting = true
        defer { isStarting = false }
        do {
            try await loadModels()
            refreshSources()
            let source = currentSource
            let pipeline = CaptionPipeline(
                recognizer: recognizer, translator: translator, mode: mode(for: preferences.general.pace),
                forcedLanguage: preferences.general.forcedLanguage
            ) { [weak self] event in
                Task { @MainActor in self?.handle(event) }
            }
            self.pipeline = pipeline
            // One ordered stream: a task per callback could reorder audio chunks.
            let (stream, input) = AsyncStream<[Float]>.makeStream(bufferingPolicy: .bufferingNewest(2_000))
            feeder = Task.detached {
                for await samples in stream { await pipeline.ingest(samples) }
            }
            feederInput = input
            try capture.start(source: source) { input.yield($0) }
            state = .listening
        } catch {
            state = .failed(error.localizedDescription)
            Log.app.error("start failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    func stop() {
        Task { await refreshModelStatus() }   // Gemma may have loaded through the fallback
        capture.stop()
        feederInput?.finish()
        feederInput = nil
        let feeder = self.feeder
        let pipeline = self.pipeline
        self.feeder = nil
        self.pipeline = nil
        Task {
            await feeder?.value
            await pipeline?.finish()
        }
        state = .ready
        speaking = false
        feed.closeOpenLine()
    }

    func clear() {
        feed.clear()
    }

    /// Re-reads whether TranslateGemma is in memory (it can load through the Apple fallback).
    func refreshModelStatus() async {
        isGemmaLoaded = await gemma.isLoaded
    }

    /// Re-reads which Apple language packs are installed.
    func appleLanguagesChanged() async {
        await apple.resetAvailability()
    }

    // MARK: - Internals

    private func handle(_ event: CaptionEvent) {
        switch event {
        case .fragment(let fragment): feed.append(fragment)
        case .speaking(let on): speaking = on
        }
    }

    private func apply(_ general: GeneralSettings) {
        // Choosing TranslateGemma loads it right away, even when stopped, so the next start is instant.
        if general.engine == .gemma { Task { try? await loadGemma() } }
        guard let pipeline else { return }
        let translator = self.translator
        let mode = mode(for: general.pace)
        Task {
            if general.engine == .gemma { try? await loadGemma() }
            await pipeline.setForcedLanguage(general.forcedLanguage)
            await pipeline.setMode(mode)
            await pipeline.setTranslator(translator)
        }
    }

    /// While listening the state is left alone: captions keep flowing (Apple or the old engine)
    /// until Gemma is ready and the pipeline switches to it.
    private func loadGemma() async throws {
        guard await !gemma.isLoaded else {
            isGemmaLoaded = true
            return
        }
        if pipeline == nil { state = .loading(String(localized: "Descargando TranslateGemma…"), progress: 0) }
        do {
            try await gemma.load { p in
                Task { @MainActor in
                    guard self.pipeline == nil else { return }
                    self.state = .loading(
                        p < 1 ? String(localized: "Descargando TranslateGemma…")
                            : String(localized: "Preparando TranslateGemma…"),
                        progress: p)
                }
            }
        } catch {
            // A failed preload must never leave the app stuck on "Descargando…" with Start disabled.
            if case .loading = state, pipeline == nil, !isStarting { state = .failed(error.localizedDescription) }
            throw error
        }
        isGemmaLoaded = true
        // During start(), loadModels() sets the final state itself.
        if case .loading = state, pipeline == nil, !isStarting { state = .ready }
    }

    private func mode(for pace: ReadingPace) -> CaptionPipeline.Mode {
        pace == .conversation ? .conversation : .sentences
    }
}

#if DIAGNOSTICS
extension CaptioningSession {
    /// Fills the UI with sample captions for screenshots.
    func showSampleCaptions() {
        state = .listening
        speaking = true
        // Lines that explain the app itself, so the screenshot shows what it does.
        feed = CaptionFeed(lines: [
            CaptionLine(
                original: "Every word is transcribed and translated right on your Mac.",
                translation: "Cada palabra se transcribe y se traduce en tu propio Mac.", language: "en"),
            CaptionLine(
                original: "This meeting is in English, but you are reading it in Spanish.",
                translation: "Esta reunión es en inglés, pero tú la estás leyendo en español.", language: "en",
                isOpen: true),
        ])
    }
}
#endif
