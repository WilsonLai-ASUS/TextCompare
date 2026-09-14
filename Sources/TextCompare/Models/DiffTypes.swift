import Foundation

enum RowKind {
    case same
    case changed
    case added      // present only on the right
    case removed    // present only on the left
}

/// Which pane the user last interacted with — determines which side
/// keyboard search / select-all / copy apply to, mirroring Beyond Compare.
enum PaneSide {
    case left
    case right
}

/// A span of a changed line that differs from its counterpart, for
/// character-level ("intraline") highlighting.
struct HighlightSpan: Identifiable {
    let id = UUID()
    let range: Range<String.Index>
}

struct DiffLine: Identifiable {
    let id = UUID()
    let number: Int          // 1-based line number within its own file
    let text: String
    let highlights: [HighlightSpan]
}

struct DiffRow: Identifiable {
    let id = UUID()
    let kind: RowKind
    let left: DiffLine?
    let right: DiffLine?
}

/// Builds the row-aligned, side-by-side diff (à la Beyond Compare) from two
/// full file texts: line-level Myers diff, then pairs up adjacent
/// delete/insert runs into "changed" rows and computes intraline highlights
/// for those pairs.
enum DiffBuilder {

    static func buildRows(leftText: String, rightText: String) -> [DiffRow] {
        let leftLines = splitLines(leftText)
        let rightLines = splitLines(rightText)
        let ops = DiffEngine.diff(leftLines, rightLines)

        var rows: [DiffRow] = []
        var leftNo = 0
        var rightNo = 0

        var i = 0
        while i < ops.count {
            switch ops[i] {
            case .equal(let line):
                leftNo += 1
                rightNo += 1
                rows.append(DiffRow(
                    kind: .same,
                    left: DiffLine(number: leftNo, text: line, highlights: []),
                    right: DiffLine(number: rightNo, text: line, highlights: [])
                ))
                i += 1

            case .delete, .insert:
                // Collect a contiguous run of deletes followed by inserts
                // (Myers naturally groups them this way) and pair them
                // line-for-line as "changed" rows; leftover lines become
                // pure removed/added rows.
                var deletes: [String] = []
                var inserts: [String] = []
                while i < ops.count, case .delete(let l) = ops[i] {
                    deletes.append(l)
                    i += 1
                }
                while i < ops.count, case .insert(let l) = ops[i] {
                    inserts.append(l)
                    i += 1
                }

                let pairCount = Swift.min(deletes.count, inserts.count)
                for p in 0..<pairCount {
                    leftNo += 1
                    rightNo += 1
                    let (lh, rh) = intralineHighlights(deletes[p], inserts[p])
                    rows.append(DiffRow(
                        kind: .changed,
                        left: DiffLine(number: leftNo, text: deletes[p], highlights: lh),
                        right: DiffLine(number: rightNo, text: inserts[p], highlights: rh)
                    ))
                }
                for d in deletes[pairCount...] {
                    leftNo += 1
                    rows.append(DiffRow(kind: .removed, left: DiffLine(number: leftNo, text: d, highlights: []), right: nil))
                }
                for ins in inserts[pairCount...] {
                    rightNo += 1
                    rows.append(DiffRow(kind: .added, left: nil, right: DiffLine(number: rightNo, text: ins, highlights: [])))
                }
            }
        }
        return rows
    }

    private static func splitLines(_ text: String) -> [String] {
        if text.isEmpty { return [] }
        var lines = text.components(separatedBy: "\n")
        // Drop a single trailing empty element caused by a final newline,
        // matching how most editors report line counts.
        if lines.last == "" {
            lines.removeLast()
        }
        return lines
    }

    /// Character-level diff between two lines, returning the ranges (within
    /// each line) that are NOT shared, for highlighting. Also used by
    /// `KeyValueDiffBuilder` to highlight the differing value portion of a
    /// CFG-mode "changed" row.
    static func intralineHighlights(_ left: String, _ right: String) -> ([HighlightSpan], [HighlightSpan]) {
        let leftChars = Array(left)
        let rightChars = Array(right)
        let ops = DiffEngine.diff(leftChars, rightChars)

        var leftSpans: [HighlightSpan] = []
        var rightSpans: [HighlightSpan] = []
        var li = left.startIndex
        var ri = right.startIndex

        for op in ops {
            switch op {
            case .equal:
                li = left.index(after: li)
                ri = right.index(after: ri)
            case .delete:
                let next = left.index(after: li)
                leftSpans.append(HighlightSpan(range: li..<next))
                li = next
            case .insert:
                let next = right.index(after: ri)
                rightSpans.append(HighlightSpan(range: ri..<next))
                ri = next
            }
        }
        return (mergeAdjacent(leftSpans, in: left), mergeAdjacent(rightSpans, in: right))
    }

    private static func mergeAdjacent(_ spans: [HighlightSpan], in text: String) -> [HighlightSpan] {
        guard !spans.isEmpty else { return [] }
        var merged: [Range<String.Index>] = [spans[0].range]
        for span in spans.dropFirst() {
            if merged[merged.count - 1].upperBound == span.range.lowerBound {
                merged[merged.count - 1] = merged[merged.count - 1].lowerBound..<span.range.upperBound
            } else {
                merged.append(span.range)
            }
        }
        return merged.map { HighlightSpan(range: $0) }
    }
}
