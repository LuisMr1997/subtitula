import Foundation

/// A piece of committed source text ready to translate. Committed text never changes.
public struct SourceFragment: Equatable, Sendable {
    public let text: String
    public let startsSentence: Bool
    public let endsSentence: Bool

    public init(text: String, startsSentence: Bool, endsSentence: Bool) {
        self.text = text
        self.startsSentence = startsSentence
        self.endsSentence = endsSentence
    }
}

/// Streaming commit policy (LocalAgreement-2): a word is shown once two consecutive Whisper
/// hypotheses agree on it. Committed words are grouped into short fragments for translation.
public struct StreamingCommitter: Sendable {
    public static let maxFragmentWords = 5
    public static let minClauseWords = 3

    private var committed: [String] = []        // surface words committed in this utterance
    private var previous: [String] = []         // previous hypothesis, aligned (after committed part)
    private var pending: [String] = []          // committed, not yet emitted as a fragment
    private var carriedTail: [String] = []      // normalized tail of the last utterance (hard cuts)
    private var atSentenceStart = true

    public init() {}

    public var committedCount: Int { committed.count }

    /// Feeds a hypothesis for the open utterance; returns fragments that became ready.
    public mutating func hypothesis(_ text: String) -> [SourceFragment] {
        let tail = alignedTail(Self.words(text))
        // Agreed prefix of the two tails, holding back the last word (it may be cut mid-word).
        var n = 0
        while n < tail.count - 1, n < previous.count, Self.norm(tail[n]) == Self.norm(previous[n]) { n += 1 }
        // Keep only the not-yet-committed part for the next comparison.
        previous = Array(tail.dropFirst(n))
        guard n > 0 else { return [] }
        commit(Array(tail[..<n]))
        return takeFragments(flush: false)
    }

    /// Utterance closed: commits the rest of the final text, flushes, and resets.
    public mutating func finalize(_ text: String) -> [SourceFragment] {
        commit(alignedTail(Self.words(text)))
        let fragments = takeFragments(flush: true)
        carriedTail = Array(committed.suffix(8).map(Self.norm))
        committed.removeAll()
        previous.removeAll()
        return fragments
    }

    // MARK: - Internals

    private mutating func commit(_ words: [String]) {
        committed += words
        pending += words
        if !words.isEmpty { carriedTail = [] }
    }

    /// Words of `hypothesis` that come after what is already committed (or carried over).
    private func alignedTail(_ hypothesis: [String]) -> [String] {
        let normalized = hypothesis.map(Self.norm)
        if committed.isEmpty {
            // Skip words repeated from the previous utterance after a hard cut.
            let skip = Self.overlap(suffixOf: carriedTail, prefixOf: normalized)
            return Array(hypothesis.dropFirst(skip))
        }
        // Find where the committed tail (last up to 3 words) appears; continue after it.
        let key = Array(committed.suffix(3).map(Self.norm))
        if let end = Self.lastMatchEnd(of: key, in: normalized) {
            return Array(hypothesis.dropFirst(end))
        }
        return Array(hypothesis.dropFirst(min(committed.count, hypothesis.count)))
    }

    private mutating func takeFragments(flush: Bool) -> [SourceFragment] {
        var out: [SourceFragment] = []
        var start = 0
        for i in pending.indices {
            let count = i - start + 1
            let w = pending[i]
            let sentenceEnd = Self.endsSentence(w)
            let clauseEnd = w.hasSuffix(",") || w.hasSuffix(";") || w.hasSuffix(":")
            if sentenceEnd || (clauseEnd && count >= Self.minClauseWords) || count >= Self.maxFragmentWords {
                out.append(make(Array(pending[start...i]), endsSentence: sentenceEnd))
                start = i + 1
            }
        }
        if flush, start < pending.count {
            out.append(make(Array(pending[start...]), endsSentence: true))
            start = pending.count
        }
        pending.removeFirst(start)
        return out
    }

    private mutating func make(_ words: [String], endsSentence: Bool) -> SourceFragment {
        let fragment = SourceFragment(
            text: words.joined(separator: " "), startsSentence: atSentenceStart, endsSentence: endsSentence)
        atSentenceStart = endsSentence
        return fragment
    }

    static func words(_ text: String) -> [String] {
        text.split(whereSeparator: \.isWhitespace).map(String.init)
    }

    static func norm(_ word: String) -> String {
        word.lowercased().filter { $0.isLetter || $0.isNumber }
    }

    static func endsSentence(_ word: String) -> Bool {
        guard let last = word.last(where: { !"\"')»”".contains($0) }) else { return false }
        return ".?!…".contains(last)
    }

    /// Largest k such that the last k items of `a` equal the first k items of `b`.
    static func overlap(suffixOf a: [String], prefixOf b: [String]) -> Int {
        var k = min(a.count, b.count)
        while k > 0 {
            if Array(a.suffix(k)) == Array(b.prefix(k)) { return k }
            k -= 1
        }
        return 0
    }

    /// End index (exclusive) of the last occurrence of `key` in `words`.
    static func lastMatchEnd(of key: [String], in words: [String]) -> Int? {
        guard !key.isEmpty, words.count >= key.count else { return nil }
        for start in stride(from: words.count - key.count, through: 0, by: -1)
        where Array(words[start..<start + key.count]) == key {
            return start + key.count
        }
        return nil
    }
}
