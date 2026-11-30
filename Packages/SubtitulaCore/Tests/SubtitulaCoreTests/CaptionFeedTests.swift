import Testing
@testable import SubtitulaCore

private func fragment(_ text: String, starts: Bool = false, ends: Bool = false) -> CaptionFragment {
    CaptionFragment(original: text, translation: text, language: "en", startsSentence: starts, endsSentence: ends)
}

@Suite("CaptionFeed")
struct CaptionFeedTests {
    @Test func fragmentsOfOneSentenceGrowOneLine() {
        var feed = CaptionFeed()
        feed.append(fragment("hola a", starts: true))
        feed.append(fragment("todos."))
        #expect(feed.lines.count == 1)
        #expect(feed.lines[0].translation == "hola a todos.")
    }

    @Test func sentenceEndClosesTheLine() {
        var feed = CaptionFeed()
        feed.append(fragment("Uno.", starts: true, ends: true))
        feed.append(fragment("dos"))
        #expect(feed.lines.count == 2)
        #expect(feed.lines[0].isOpen == false)
        #expect(feed.lines[1].isOpen == true)
    }

    @Test func newSentenceStartsANewLineEvenIfOpen() {
        var feed = CaptionFeed()
        feed.append(fragment("uno", starts: true))
        feed.append(fragment("Dos", starts: true))
        #expect(feed.lines.count == 2)
        #expect(feed.lines[0].isOpen == false)
    }

    @Test func longLinesAreCapped() {
        var feed = CaptionFeed()
        let five = "a b c d e"
        feed.append(fragment(five, starts: true))
        for _ in 0..<6 { feed.append(fragment(five)) }
        #expect(feed.lines.count == 2)
        #expect(feed.lines[0].translation.split(separator: " ").count <= CaptionFeed.maxOpenLineWords + 4)
    }

    @Test func keepsAtMostMaxLines() {
        var feed = CaptionFeed()
        for i in 0..<(CaptionFeed.maxLines + 20) { feed.append(fragment("l\(i).", starts: true, ends: true)) }
        #expect(feed.lines.count == CaptionFeed.maxLines)
        #expect(feed.lines.last?.translation == "l\(CaptionFeed.maxLines + 19).")
    }

    @Test func closeAndClear() {
        var feed = CaptionFeed()
        feed.append(fragment("abierta", starts: true))
        feed.closeOpenLine()
        #expect(feed.lines[0].isOpen == false)
        feed.clear()
        #expect(feed.lines.isEmpty)
    }
}
