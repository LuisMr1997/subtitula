import Foundation

/// One caption line: a sentence that grows while it is open and never changes after.
public struct CaptionLine: Identifiable, Equatable, Sendable {
    public let id: UUID
    public var original: String
    public var translation: String
    public var language: String
    /// Still receiving fragments of the same sentence.
    public var isOpen: Bool

    public init(id: UUID = UUID(), original: String, translation: String, language: String, isOpen: Bool = false) {
        self.id = id
        self.original = original
        self.translation = translation
        self.language = language
        self.isOpen = isOpen
    }
}

/// Append-only list of caption lines built from pipeline fragments.
public struct CaptionFeed: Equatable, Sendable {
    /// Longest a growing line gets before a new one starts (keeps two lines readable).
    public static let maxOpenLineWords = 26
    public static let maxLines = 100

    public private(set) var lines: [CaptionLine] = []

    public init(lines: [CaptionLine] = []) {
        self.lines = lines
    }

    public mutating func append(_ fragment: CaptionFragment) {
        if let i = lines.indices.last, lines[i].isOpen, !fragment.startsSentence,
           lines[i].translation.split(separator: " ").count < Self.maxOpenLineWords {
            lines[i].original += " " + fragment.original
            lines[i].translation += " " + fragment.translation
            lines[i].isOpen = !fragment.endsSentence
        } else {
            closeOpenLine()
            lines.append(CaptionLine(
                original: fragment.original, translation: fragment.translation,
                language: fragment.language, isOpen: !fragment.endsSentence))
        }
        if lines.count > Self.maxLines { lines.removeFirst(lines.count - Self.maxLines) }
    }

    /// The speaker stopped (or capture ended): the current sentence will not grow anymore.
    public mutating func closeOpenLine() {
        if let i = lines.indices.last, lines[i].isOpen { lines[i].isOpen = false }
    }

    public mutating func clear() {
        lines.removeAll()
    }
}
