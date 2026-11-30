import Foundation
import Testing
@testable import SubtitulaCore

private let sr = 16_000

private func tone(_ seconds: Double, amp: Float = 0.1) -> [Float] {
    (0..<Int(seconds * Double(sr))).map { amp * sinf(Float($0) * 2 * .pi * 220 / Float(sr)) }
}

private func silence(_ seconds: Double) -> [Float] {
    [Float](repeating: 0, count: Int(seconds * Double(sr)))
}

private func feed(_ segmenter: inout SpeechSegmenter, _ audio: [Float], chunk: Int = 480) -> [[Float]] {
    var out: [[Float]] = []
    var i = 0
    while i < audio.count {
        out += segmenter.append(Array(audio[i..<min(i + chunk, audio.count)]))
        i += chunk
    }
    return out
}

@Suite("SpeechSegmenter")
struct SpeechSegmenterTests {
    @Test func silenceYieldsNothing() {
        var s = SpeechSegmenter()
        #expect(feed(&s, silence(5)).isEmpty)
        #expect(s.activeSpeech == nil)
    }

    @Test func speechThenPauseYieldsOneSegmentWithPadding() {
        var s = SpeechSegmenter()
        let segments = feed(&s, silence(1) + tone(2) + silence(1.5))
        #expect(segments.count == 1)
        let seconds = Double(segments.first?.count ?? 0) / Double(sr)
        #expect(seconds >= 2.0 && seconds <= 3.5)
    }

    @Test func twoUtterancesYieldTwoSegments() {
        var s = SpeechSegmenter()
        #expect(feed(&s, tone(1.5) + silence(1) + tone(1.5) + silence(1)).count == 2)
    }

    @Test func shortClickIsIgnored() {
        var s = SpeechSegmenter()
        #expect(feed(&s, silence(1) + tone(0.1, amp: 0.2) + silence(2)).isEmpty)
    }

    @Test func continuousSpeechIsSplitIntoShortChunks() {
        var s = SpeechSegmenter()
        let segments = feed(&s, tone(40))
        #expect(segments.count >= 4)
        #expect(segments.allSatisfy { $0.count <= SpeechSegmenter.hardMaxSamples })
        #expect(SpeechSegmenter.hardMaxSamples <= 8 * sr)
    }

    @Test func speakingFlagFollowsSpeech() {
        var s = SpeechSegmenter()
        _ = feed(&s, tone(1.2))
        #expect((s.activeSpeech?.count ?? 0) >= sr)
        #expect(s.isSpeaking)
        _ = feed(&s, silence(1))
        #expect(!s.isSpeaking)
    }

    @Test func longUtteranceIsCutAtFirstShortPauseAfterSoftLimit() {
        var s = SpeechSegmenter()
        #expect(feed(&s, tone(5) + silence(0.25) + tone(2) + silence(1.5)).count == 2)
    }

    @Test func hardCutLandsOnTheQuietestMoment() {
        var s = SpeechSegmenter()
        let segments = feed(&s, tone(6.5, amp: 0.2) + tone(0.2, amp: 0.03) + tone(4, amp: 0.2))
        let first = Double(segments.first?.count ?? 0) / Double(sr)
        #expect(first >= 6.4 && first <= 6.8)
    }

    @Test func hardCutsKeepEverySample() {
        var s = SpeechSegmenter()
        let audio = tone(20)
        var segments = feed(&s, audio)
        if let tail = s.flush() { segments.append(tail) }
        #expect(abs(segments.reduce(0) { $0 + $1.count } - audio.count) <= SpeechSegmenter.frameSamples)
    }
}
