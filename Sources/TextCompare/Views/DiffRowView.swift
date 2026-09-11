import SwiftUI

/// Renders one line of one side of a diff row: gutter line number + text,
/// with intraline change spans painted as a highlighted background.
struct DiffLinePane: View {
    let line: DiffLine?
    let rowKind: RowKind
    let backgroundTint: Color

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
        .background(backgroundTint)
    }

    private func attributed(for line: DiffLine) -> AttributedString {
        var attr = AttributedString(line.text)
        for span in line.highlights {
            if let lower = AttributedString.Index(span.range.lowerBound, within: attr),
               let upper = AttributedString.Index(span.range.upperBound, within: attr) {
                attr[lower..<upper].backgroundColor = Color.yellow.opacity(0.55)
            }
        }
        return attr
    }
}

struct DiffRowView: View {
    let row: DiffRow
    let isCurrent: Bool

    var body: some View {
        HStack(spacing: 0) {
            DiffLinePane(line: row.left, rowKind: row.kind, backgroundTint: tint(forSide: .left))
                .frame(maxWidth: .infinity, alignment: .leading)
            Divider()
            DiffLinePane(line: row.right, rowKind: row.kind, backgroundTint: tint(forSide: .right))
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(alignment: .leading) {
            if isCurrent {
                Rectangle().fill(Color.accentColor).frame(width: 3)
            }
        }
        .id(row.id)
    }

    private enum Side { case left, right }

    private func tint(forSide side: Side) -> Color {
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
