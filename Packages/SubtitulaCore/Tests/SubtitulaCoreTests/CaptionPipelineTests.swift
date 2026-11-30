import Foundation
import Synchronization
import Testing
@testable import SubtitulaCore

/// Returns scripted transcripts; each call pops the next one (the last one repeats).
private final class FakeRecognizer: SpeechRecognizer {
    private let script: Mutex<[Transcript]>
    init(_ script: [Transcript]) { self.script = Mutex(script) }

    func transcribe(_ audio: [Float], language: String?) async throws -> Transcript? {
        script.withLock { s in s.count > 1 ? s.removeFirst() : s.first }
    }
}

/// "Translates" by tagging the text; can refuse some languages.
private final class FakeTranslator: Translator {
    let tag: String
    let unavailable: Set<String>
    let calls = Mutex<[String]>([])
    init(tag: String, unavailable: Set<String> = []) {
        self.tag = tag
        self.unavailable = unavailable
    }

    func translate(_ text: String, from source: String, to target: String) async throws -> String {
        if unavailable.contains(source) { throw TranslatorError.languageUnavailable(source: source, target: target) }
        calls.withLock { $0.append(text) }
        return "\(tag)(\(text))"
    }
}

private final class EventLog: Sendable {
    let events = Mutex<[CaptionEvent]>([])
    func add(_ e: CaptionEvent) { events.withLock { $0.append(e) } }
    var fragments: [CaptionFragment] {
        events.withLock { $0.compactMap { if case .fragment(let f) = $0 { f } else { nil } } }
    }
}

private func speech(_ seconds: Double) -> [Float] {
    (0..<Int(seconds * 16_000)).map { 0.1 * sinf(Float($0) * 2 * .pi * 220 / 16_000) }
}

private func silence(_ seconds: Double) -> [Float] { [Float](repeating: 0, count: Int(seconds * 16_000)) }

private func run(_ pipeline: CaptionPipeline, _ audio: [Float]) async {
    var i = 0
    while i < audio.count {
        await pipeline.ingest(Array(audio[i..<min(i + 1_600, audio.count)]))
        i += 1_600
    }
    await pipeline.finish()
}

@Suite("CaptionPipeline")
struct CaptionPipelineTests {
    @Test func sentencesModeEmitsOneTranslatedFragmentPerUtterance() async {
        let log = EventLog()
        let pipeline = CaptionPipeline(
            recognizer: FakeRecognizer([Transcript(text: "Good morning everyone.", language: "en")]),
            translator: FakeTranslator(tag: "T"), mode: .sentences, onEvent: log.add)
        await run(pipeline, speech(2) + silence(1))
        #expect(log.fragments.map(\.translation) == ["T(Good morning everyone.)"])
        #expect(log.fragments.first?.endsSentence == true)
    }

    @Test func conversationModeEmitsEverySourceWordOnceInOrder() async {
        let log = EventLog()
        let recognizer = FakeRecognizer([
            Transcript(text: "So in today's video", language: "en"),
            Transcript(text: "So in today's video I want to", language: "en"),
            Transcript(text: "So in today's video I want to show you how", language: "en"),
            Transcript(text: "So in today's video I want to show you how we built it.", language: "en"),
        ])
        let pipeline = CaptionPipeline(recognizer: recognizer, translator: FakeTranslator(tag: "T"), onEvent: log.add)
        await run(pipeline, speech(4) + silence(1))
        let source = log.fragments.map(\.original).joined(separator: " ")
        #expect(source == "So in today's video I want to show you how we built it.")
        #expect(log.fragments.count >= 2, "streaming emits before the utterance ends")
    }

    @Test func spanishIsNotTranslated() async {
        let log = EventLog()
        let translator = FakeTranslator(tag: "T")
        let pipeline = CaptionPipeline(
            recognizer: FakeRecognizer([Transcript(text: "Hola a todos.", language: "es")]),
            translator: translator, mode: .sentences, onEvent: log.add)
        await run(pipeline, speech(1.5) + silence(1))
        #expect(log.fragments.map(\.translation) == ["Hola a todos."])
        #expect(translator.calls.withLock { $0.isEmpty })
    }

    @Test func fallbackTranslatorIsUsedWhenTheLanguageIsUnavailable() async {
        let log = EventLog()
        let translator = FallbackTranslator(
            primary: FakeTranslator(tag: "Apple", unavailable: ["pt"]), fallback: FakeTranslator(tag: "Gemma"))
        let pipeline = CaptionPipeline(
            recognizer: FakeRecognizer([Transcript(text: "Bom dia.", language: "pt")]),
            translator: translator, mode: .sentences, onEvent: log.add)
        await run(pipeline, speech(1.5) + silence(1))
        #expect(log.fragments.map(\.translation) == ["Gemma(Bom dia.)"])
    }

    @Test func speakingEventsBracketSpeech() async {
        let log = EventLog()
        let pipeline = CaptionPipeline(
            recognizer: FakeRecognizer([Transcript(text: "Hi.", language: "en")]),
            translator: FakeTranslator(tag: "T"), mode: .sentences, onEvent: log.add)
        await run(pipeline, silence(0.5) + speech(1.5) + silence(1))
        let speaking = log.events.withLock { $0.compactMap { if case .speaking(let on) = $0 { on } else { nil } } }
        #expect(speaking == [true, false])
    }

    @Test func noSpeechProducesNoCaptions() async {
        let log = EventLog()
        let pipeline = CaptionPipeline(
            recognizer: FakeRecognizer([Transcript(text: "unused", language: "en")]),
            translator: FakeTranslator(tag: "T"), onEvent: log.add)
        await run(pipeline, silence(3))
        #expect(log.fragments.isEmpty)
    }
}
