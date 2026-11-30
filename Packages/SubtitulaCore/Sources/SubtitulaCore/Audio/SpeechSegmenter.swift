import Foundation

/// Splits a 16 kHz mono stream into utterances using an adaptive energy threshold.
/// Chunks are kept short (a few seconds) because Whisper + translation time grows with length.
public struct SpeechSegmenter: Sendable {
    public static let sampleRate = 16_000
    public static let frameSamples = 1_600                // 100 ms
    public static let softMaxSamples = 4 * 16_000          // after this, cut at the first short pause
    public static let hardMaxSamples = 7 * 16_000          // never let a segment grow past this
    public static let hardCutSearchFrames = 15             // at the hard limit, cut at the quietest of the last 1.5 s
    public static let endSilenceFrames = 5                 // 500 ms of silence closes an utterance
    public static let minSpeechFrames = 3                  // ignore clicks shorter than 300 ms
    public static let prerollFrames = 3                    // keep 300 ms before speech starts
    public static let minThreshold: Float = 0.004

    private var pending: [Float] = []
    private var preroll: [[Float]] = []
    private var current: [Float] = []
    private var frameEnergies: [Float] = []         // RMS of each 100 ms frame in `current`
    private var inSpeech = false
    private var speechFrames = 0
    private var silenceRun = 0
    private var noiseFloor: Float = 0.001

    public init() {}

    /// Current utterance while someone is talking (for partial captions).
    public var activeSpeech: [Float]? {
        inSpeech && speechFrames >= Self.minSpeechFrames ? current : nil
    }

    /// Cheap flag for the "someone is talking" indicator (no copy).
    public var isSpeaking: Bool { inSpeech && speechFrames >= Self.minSpeechFrames }

    /// Feeds samples; returns the utterances that were closed by this call.
    public mutating func append(_ samples: [Float]) -> [[Float]] {
        pending.append(contentsOf: samples)
        var closed: [[Float]] = []
        var offset = 0
        while pending.count - offset >= Self.frameSamples {
            let frame = Array(pending[offset..<offset + Self.frameSamples])
            offset += Self.frameSamples
            if let segment = process(frame) { closed.append(segment) }
        }
        pending.removeFirst(offset)
        return closed
    }

    /// Closes the open utterance, if any (used when capture stops).
    public mutating func flush() -> [Float]? {
        guard inSpeech else { return nil }
        return finish()
    }

    private mutating func process(_ frame: [Float]) -> [Float]? {
        let rms = Self.rms(frame)
        let threshold = max(Self.minThreshold, noiseFloor * 3)
        let isSpeech = rms > threshold
        if !isSpeech { noiseFloor = noiseFloor * 0.95 + rms * 0.05 }

        if !inSpeech {
            guard isSpeech else {
                preroll.append(frame)
                if preroll.count > Self.prerollFrames { preroll.removeFirst() }
                return nil
            }
            inSpeech = true
            current = preroll.flatMap { $0 }
            frameEnergies = preroll.map { Self.rms($0) }
            preroll.removeAll()
        }

        current.append(contentsOf: frame)
        frameEnergies.append(rms)
        if isSpeech {
            speechFrames += 1
            silenceRun = 0
        } else {
            silenceRun += 1
            if silenceRun >= Self.endSilenceFrames { return finish() }
            if current.count >= Self.softMaxSamples { return finish() }
        }
        if current.count >= Self.hardMaxSamples { return cutAtQuietestFrame() }
        return nil
    }

    /// No pause found: cut between words (quietest recent frame) and keep the rest for the next chunk.
    private mutating func cutAtQuietestFrame() -> [Float]? {
        let searchStart = max(Self.minSpeechFrames, frameEnergies.count - Self.hardCutSearchFrames)
        var cutFrame = frameEnergies.count
        var lowest = Float.greatestFiniteMagnitude
        for i in searchStart..<frameEnergies.count where frameEnergies[i] < lowest {
            lowest = frameEnergies[i]
            cutFrame = i
        }
        let cutSample = cutFrame * Self.frameSamples
        let segment = Array(current[..<cutSample])
        current = Array(current[cutSample...])
        frameEnergies = Array(frameEnergies[cutFrame...])
        speechFrames = frameEnergies.count       // the carried-over audio is speech
        silenceRun = 0
        return segment
    }

    private mutating func finish() -> [Float]? {
        // Drop most of the trailing silence, keep ~200 ms.
        let trailing = max(0, silenceRun - 2) * Self.frameSamples
        let segment = Array(current.dropLast(min(trailing, current.count)))
        let valid = speechFrames >= Self.minSpeechFrames
        current.removeAll()
        frameEnergies.removeAll()
        inSpeech = false
        speechFrames = 0
        silenceRun = 0
        return valid ? segment : nil
    }

    public static func rms(_ x: [Float]) -> Float {
        guard !x.isEmpty else { return 0 }
        var sum: Float = 0
        for v in x { sum += v * v }
        return (sum / Float(x.count)).squareRoot()
    }
}
