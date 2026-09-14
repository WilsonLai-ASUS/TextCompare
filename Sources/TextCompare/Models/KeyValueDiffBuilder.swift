import Foundation

/// Builds the row-aligned diff for CFG mode: parses both file texts as
/// `key=value` lines and pairs entries by key rather than by line position,
/// so reordering keys between the two files is never reported as a change.
enum KeyValueDiffBuilder {

    struct Entry {
        let value: String
        let lineNumber: Int
    }

    static func buildRows(leftText: String, rightText: String) -> [DiffRow] {
        let left = parse(leftText)
        let right = parse(rightText)
        let keys = Set(left.keys).union(right.keys).sorted()

        return keys.map { key in
            let l = left[key]
            let r = right[key]

            let kind: RowKind
            var leftHighlights: [HighlightSpan] = []
            var rightHighlights: [HighlightSpan] = []

            if let l, let r {
                if l.value == r.value {
                    kind = .same
                } else {
                    kind = .changed
                    (leftHighlights, rightHighlights) = DiffBuilder.intralineHighlights(
                        "\(key)=\(l.value)", "\(key)=\(r.value)"
                    )
                }
            } else if l != nil {
                kind = .removed
            } else {
                kind = .added
            }

            let leftLine = l.map { DiffLine(number: $0.lineNumber, text: "\(key)=\($0.value)", highlights: leftHighlights) }
            let rightLine = r.map { DiffLine(number: $0.lineNumber, text: "\(key)=\($0.value)", highlights: rightHighlights) }

            return DiffRow(kind: kind, left: leftLine, right: rightLine)
        }
    }

    /// Parses `key=value` lines, splitting on the first `=` and trimming
    /// the key. Blank lines and lines with no `=` are skipped. When a key
    /// appears more than once, the last occurrence wins.
    static func parse(_ text: String) -> [String: Entry] {
        var lines = text.components(separatedBy: "\n")
        if lines.last == "" {
            lines.removeLast()
        }

        var result: [String: Entry] = [:]
        for (index, line) in lines.enumerated() {
            // Splitting on "\n" leaves a trailing "\r" on every line of a
            // CRLF file; strip it so comparing a CRLF file against an LF
            // file doesn't make every value look different.
            let rawLine = line.hasSuffix("\r") ? String(line.dropLast()) : line
            guard let eq = rawLine.firstIndex(of: "=") else { continue }
            let key = rawLine[rawLine.startIndex..<eq].trimmingCharacters(in: .whitespaces)
            guard !key.isEmpty else { continue }
            let value = String(rawLine[rawLine.index(after: eq)...])
            result[key] = Entry(value: value, lineNumber: index + 1)
        }
        return result
    }
}
