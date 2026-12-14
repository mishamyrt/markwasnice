import Foundation

struct EditorTextStatistics: Equatable, Sendable {
    let characterCount: Int
    let wordCount: Int
    let sentenceCount: Int

    private static func wordCount(in text: String) -> Int {
        text.split { character in
            character.isWhitespace || character.isPunctuation
        }.count
    }

    private static func sentenceCount(in text: String) -> Int {
        var count = 0
        text.enumerateSubstrings(
            in: text.startIndex ..< text.endIndex,
            options: [.bySentences, .substringNotRequired]
        ) { _, _, _, _ in
            count += 1
        }
        return count
    }

    static func count(in text: String) -> Self {
        Self(
            characterCount: text.count,
            wordCount: wordCount(in: text),
            sentenceCount: sentenceCount(in: text)
        )
    }
}

/// Keep totals paired with the exact source they describe. Debouncing may
/// skip any number of edits between two completed counts.
struct DocumentStatisticsSnapshot: Sendable {
    let text: String
    let counts: EditorTextStatistics

    init(text: String, previous: Self? = nil) {
        self.text = text
        counts = previous?.updatedCounts(for: text) ?? .count(in: text)
    }

    private func updatedCounts(for newText: String) -> EditorTextStatistics? {
        let change = MarkdownStyleRangeDiffer.sourceChange(from: text, to: newText)
        guard change.hasSourceEdits else {
            return counts
        }

        let old = text as NSString
        let new = newText as NSString
        let removed = Self.lines(around: change.previousRange, in: old)
        let added = Self.lines(around: change.currentRange, in: new)

        // The untouched prefix and suffix must match. A full count is also
        // cheaper when recounting both windows would scan most of the file.
        guard removed.location == added.location,
              old.length - NSMaxRange(removed) == new.length - NSMaxRange(added),
              removed.length + added.length < new.length
        else {
            return nil
        }

        let before = EditorTextStatistics.count(in: old.substring(with: removed))
        let after = EditorTextStatistics.count(in: new.substring(with: added))
        return EditorTextStatistics(
            characterCount: counts.characterCount - before.characterCount + after
                .characterCount,
            wordCount: counts.wordCount - before.wordCount + after.wordCount,
            sentenceCount: counts.sentenceCount - before.sentenceCount + after
                .sentenceCount
        )
    }

    /// Include a neighbor on each side before expanding to full lines.
    /// This covers joins, splits and edits inside CRLF or a grapheme.
    private static func lines(around edit: NSRange, in text: NSString) -> NSRange {
        let start = max(0, edit.location - 1)
        let end = min(text.length, NSMaxRange(edit) + 1)
        return text.lineRange(for: NSRange(location: start, length: end - start))
    }
}
