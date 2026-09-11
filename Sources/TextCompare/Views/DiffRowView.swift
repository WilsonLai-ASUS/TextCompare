import SwiftUI

/// Renders one line of one side of a diff row: gutter line number + text,
/// with intraline change spans and search matches painted as highlighted
/// backgrounds.
struct DiffLinePane: View {
    let line: DiffLine?
    let rowKind: RowKind
    let backgroundTint: Color
    /// Non-empty only when this pane's side is the active (searched) side.
    var searchQuery: String = ""
    var isSelectAllTinted: Bool = false
    var isCurrentSearchMatch: Bool = false

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Text(line.map { String($0.number) } ?? "")
                .font(.system(.body, design: .monospaced))
                .foregroundStyle(.secondary)
                .frame(width: 44, alignment: .trailing)

            if let line {
                Text(attributed(for: line))
                    .font(.system(.body, design: .monospaced))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .textSelection(.enabled)
            } else {
                Text("")
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 1)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            ZStack {
                backgroundTint
                if isSelectAllTinted {
                    Color.accentColor.opacity(0.22)
                }
            }
        }
        .overlay {
            if isCurrentSearchMatch {
                Rectangle().strokeBorder(Color.orange, lineWidth: 2)
            }
        }
    }

    private func attributed(for line: DiffLine) -> AttributedString {
        var attr = AttributedString(line.text)
        for span in line.highlights {
            if let lower = AttributedString.Index(span.range.lowerBound, within: attr),
               let upper = AttributedString.Index(span.range.upperBound, within: attr) {
                attr[lower..<upper].backgroundColor = Color.yellow.opacity(0.55)
            }
        }
        if !searchQuery.isEmpty {
            var searchRange = line.text.startIndex..<line.text.endIndex
            while let found = line.text.range(of: searchQuery, options: .caseInsensitive, range: searchRange) {
                if let lower = AttributedString.Index(found.lowerBound, within: attr),
                   let upper = AttributedString.Index(found.upperBound, within: attr) {
                    attr[lower..<upper].backgroundColor = Color.orange.opacity(0.65)
                }
                searchRange = found.upperBound..<line.text.endIndex
            }
        }
        return attr
    }
}

struct DiffRowView: View {
    let row: DiffRow
    let isCurrentDiff: Bool
    let activeSide: PaneSide
    let searchQuery: String
    let isCurrentSearchMatch: Bool
    let isSelectAllActive: Bool
    let onActivateSide: (PaneSide) -> Void

    var body: some View {
        HStack(spacing: 0) {
            DiffLinePane(
                line: row.left,
                rowKind: row.kind,
                backgroundTint: tint(forSide: .left),
                searchQuery: activeSide == .left ? searchQuery : "",
                isSelectAllTinted: isSelectAllActive && activeSide == .left,
                isCurrentSearchMatch: isCurrentSearchMatch && activeSide == .left
            )
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            .onTapGesture { onActivateSide(.left) }

            Divider()

            DiffLinePane(
                line: row.right,
                rowKind: row.kind,
                backgroundTint: tint(forSide: .right),
                searchQuery: activeSide == .right ? searchQuery : "",
                isSelectAllTinted: isSelectAllActive && activeSide == .right,
                isCurrentSearchMatch: isCurrentSearchMatch && activeSide == .right
            )
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            .onTapGesture { onActivateSide(.right) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(alignment: .leading) {
            if isCurrentDiff {
                Rectangle().fill(Color.accentColor).frame(width: 3)
            }
        }
        .id(row.id)
    }

    private func tint(forSide side: PaneSide) -> Color {
        switch row.kind {
        case .same:
            return .clear
        case .changed:
            return Color.yellow.opacity(0.12)
        case .removed:
            return side == .left ? Color.red.opacity(0.16) : Color.gray.opacity(0.12)
        case .added:
            return side == .right ? Color.green.opacity(0.16) : Color.gray.opacity(0.12)
        }
    }
}
