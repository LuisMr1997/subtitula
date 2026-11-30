import Testing
@testable import SubtitulaCore

@Suite("StreamingCommitter")
struct StreamingCommitterTests {
    @Test func commitsOnlyAfterTwoHypothesesAgreeAndHoldsLastWord() {
        var c = StreamingCommitter()
        #expect(c.hypothesis("Hello everyone thanks").isEmpty)
        let fragments = c.hypothesis("Hello everyone, thanks for")
        #expect(c.committedCount == 3)
        #expect(fragments.isEmpty)
    }

    @Test func comparisonIgnoresCaseAndPunctuation() {
        var c = StreamingCommitter()
        _ = c.hypothesis("so in today's video I want")
        _ = c.hypothesis("So, in today's video, I want to show")
        #expect(c.committedCount == 6)
    }

    @Test func sentenceEndClosesAFragment() {
        var c = StreamingCommitter()
        _ = c.hypothesis("Good morning everyone. Let's review the")
        let fragments = c.hypothesis("Good morning everyone. Let's review the numbers")
        #expect(fragments.map(\.text) == ["Good morning everyone."])
        #expect(fragments.first?.endsSentence == true)
    }

    @Test func maxWordsForceAFragment() {
        var c = StreamingCommitter()
        let words = "one two three four five six seven"
        _ = c.hypothesis(words)
        let fragments = c.hypothesis(words + " eight")
        #expect(fragments.first?.text == "one two three four five")
        #expect(fragments.first?.endsSentence == false)
    }

    @Test func disagreeingWordWaits() {
        var c = StreamingCommitter()
        _ = c.hypothesis("we built our homes")
        _ = c.hypothesis("we built our home studio")
        #expect(c.committedCount == 3)
    }

    @Test func eachPassCommitsNewlyAgreedWords() {
        var c = StreamingCommitter()
        _ = c.hypothesis("So in today's video I want")
        _ = c.hypothesis("So in today's video I want to show you how we")
        let first = c.committedCount
        _ = c.hypothesis("So in today's video I want to show you how we built our home")
        #expect(first == 6)
        #expect(c.committedCount == 11)
    }

    @Test func finalizeEmitsTheRestOnceAndResets() {
        var c = StreamingCommitter()
        _ = c.hypothesis("thanks for joining the")
        _ = c.hypothesis("thanks for joining the call today")
        let all = c.finalize("Thanks for joining the call today.").map(\.text).joined(separator: " ")
        #expect(all.lowercased() == "thanks for joining the call today.")
        #expect(c.committedCount == 0)
    }

    @Test func rewrittenEarlierWordsAreNotEmittedTwice() {
        var c = StreamingCommitter()
        _ = c.hypothesis("I learned that the hard way during")
        _ = c.hypothesis("I learned that the hard way during the")
        let all = c.finalize("And I learned that the hard way during the first month.").map(\.text).joined(separator: " ")
        #expect(all.hasSuffix("the first month."))
        #expect(!all.contains("learned"))
    }

    @Test func wordsCarriedOverAHardCutAreSkipped() {
        var c = StreamingCommitter()
        _ = c.hypothesis("which is probably the most important piece because")
        _ = c.hypothesis("which is probably the most important piece because if")
        _ = c.finalize("which is probably the most important")
        _ = c.hypothesis("piece because if your desk")
        let all = c.finalize("piece because if your desk is too low.").map(\.text).joined(separator: " ")
        #expect(all == "if your desk is too low.")
    }
}

@Suite("FragmentFormatter")
struct FragmentFormatterTests {
    @Test(arguments: [
        ("Y el resto lo encontramos.", false, false, "y el resto lo encontramos"),
        ("Hola a todos.", true, true, "Hola a todos."),
        ("¿Alguien tiene preguntas?", false, true, "¿alguien tiene preguntas?"),
    ])
    func clean(input: String, starts: Bool, ends: Bool, expected: String) {
        #expect(FragmentFormatter.clean(input, startsSentence: starts, endsSentence: ends) == expected)
    }
}
