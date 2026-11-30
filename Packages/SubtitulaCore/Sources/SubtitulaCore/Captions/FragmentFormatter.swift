import Foundation

/// Makes translated fragments read as one flowing sentence.
public enum FragmentFormatter {
    public static func clean(_ translation: String, startsSentence: Bool, endsSentence: Bool) -> String {
        var t = translation.trimmingCharacters(in: .whitespacesAndNewlines)
        if !endsSentence {
            while let last = t.last, ".…".contains(last) { t.removeLast() }
        }
        if !startsSentence, let i = t.firstIndex(where: { $0.isLetter }) {
            t.replaceSubrange(i...i, with: t[i...i].lowercased())
        }
        return t
    }
}
