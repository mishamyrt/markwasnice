import Testing
@testable import Markwasnice

@MainActor
struct StatusBarStatisticsTests {
    @Test func selectionStatisticsApplyOnlyToTheLatestSelection() async {
        let session = EditorDocumentSession(
            text: "",
            fileURL: nil,
            isEdited: false,
            settings: EditorSettings(
                textSizeScale: 1, maxTextColumns: 64,
                tabInsertionMode: .spaces, tabWidth: 4
            )
        ) {}
        session.markdownEditorView(
            session.editorView,
            didChangeSelectionText: String(repeating: "Long selection. ", count: 50000)
        )
        #expect(session.shellState.selectionStatistics == nil)
        session.markdownEditorView(session.editorView, didChangeSelectionText: "New.")
        await session.waitForSelectionStatistics()
        #expect(session.shellState.selectionStatistics?.characterCount == 4)
        #expect(session.shellState.selectionStatistics?.wordCount == 1)
        session.markdownEditorView(session.editorView, didChangeSelectionText: nil)
        #expect(session.shellState.selectionStatistics == nil)
        await session.waitForSelectionStatistics()
        #expect(session.shellState.selectionStatistics == nil)
    }

    @Test func formatsAllStatusBarMetrics() {
        let state = EditorShellState()
        state.characterCount = 512
        state.wordCount = 88
        state.sentenceCount = 7

        #expect(state.characterCountText == "512 characters")
        #expect(state.wordCountText == "88 words")
        #expect(state.sentenceCountText == "7 sentences")
        #expect(state.readingTimeText == "26 sec. reading")
        #expect(state.speakingTimeText == "41 sec. speaking")
    }

    @Test func usesSingularMetricLabels() {
        let state = EditorShellState()
        state.characterCount = 1
        state.wordCount = 1
        state.sentenceCount = 1

        #expect(state.characterCountText == "1 character")
        #expect(state.wordCountText == "1 word")
        #expect(state.sentenceCountText == "1 sentence")
    }

    @Test func countsEnglishAndRussianSentences() {
        let text = "One sentence. Это второе! Is this the third?"

        #expect(EditorTextStatistics.count(in: text).sentenceCount == 3)
        #expect(EditorTextStatistics.count(in: "").sentenceCount == 0)
    }

    @Test func incrementalCountsMatchFullCountsAcrossEdits() {
        // Leave enough unchanged lines to exercise the incremental path.
        let padding = String(repeating: "A sentence. Ещё одна!\n", count: 10)
        var snapshot = DocumentStatisticsSnapshot(text: "")
        for middle in [
            "Hello world!", "Hello\nworld!", "Hello\r\nworld!", "Helloworld!",
            "Привет! Как дела?", "Привет! Как дела?", "👩‍💻 кофе", "👩‍💻 кофе\u{301}",
            "👩‍🚀 кофе\u{301}", "One.\u{2028}Two.", "One.\u{2029}Two.", "",
        ] {
            let text = padding + middle + padding
            snapshot = DocumentStatisticsSnapshot(text: text, previous: snapshot)
            #expect(snapshot.counts == EditorTextStatistics.count(in: text))
        }

        for text in ["Я" + padding + padding, "Я" + padding + padding + "!", "", "Hi."] {
            snapshot = DocumentStatisticsSnapshot(text: text, previous: snapshot)
            #expect(snapshot.counts == EditorTextStatistics.count(in: text))
        }
    }

    @Test func usesConfiguredReadingAndSpeakingSpeeds() {
        let state = EditorShellState(
            readingWordsPerMinute: 120,
            speakingWordsPerMinute: 60
        )
        state.wordCount = 120

        #expect(state.readingTimeText == "1 min. reading")
        #expect(state.speakingTimeText == "2 min. speaking")
    }

    @Test func usesSelectionStatisticsUntilSelectionIsCleared() {
        let state = EditorShellState()
        state.characterCount = 512
        state.wordCount = 88
        state.sentenceCount = 7
        state.selectionStatistics = EditorTextStatistics(
            characterCount: 42,
            wordCount: 12,
            sentenceCount: 2
        )

        #expect(state.characterCountText == "42 characters")
        #expect(state.wordCountText == "12 words")
        #expect(state.sentenceCountText == "2 sentences")
        #expect(state.readingTimeText == "4 sec. reading")
        #expect(state.speakingTimeText == "6 sec. speaking")

        state.selectionStatistics = nil

        #expect(state.characterCountText == "512 characters")
        #expect(state.wordCountText == "88 words")
        #expect(state.sentenceCountText == "7 sentences")
    }
}
