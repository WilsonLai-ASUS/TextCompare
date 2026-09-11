import Foundation
import Combine

enum FilterMode: String, CaseIterable {
    case all = "All"
    case diffsOnly = "Diffs"
    case sameOnly = "Same"
}

@MainActor
final class CompareDocument: ObservableObject {

    @Published var leftFile: FileInfo?
    @Published var rightFile: FileInfo?
    @Published var rows: [DiffRow] = []
    @Published var filter: FilterMode = .all
    @Published var currentDiffIndex: Int = -1
    @Published var isLoading = false
    @Published var loadTime: TimeInterval = 0
    @Published var errorMessage: String?

    /// Indices into `rows` for every non-"same" row, used for Next/Prev navigation.
    private var diffRowIndices: [Int] = []

    var isBinaryIdentical: Bool {
        guard let l = leftFile, let r = rightFile else { return false }
        return l.byteSize == r.byteSize && rows.allSatisfy { $0.kind == .same }
    }

    var visibleRows: [DiffRow] {
        switch filter {
        case .all: return rows
        case .diffsOnly: return rows.filter { $0.kind != .same }
        case .sameOnly: return rows.filter { $0.kind == .same }
        }
    }

    func openLeft(_ url: URL) { load(url, isLeft: true) }
    func openRight(_ url: URL) { load(url, isLeft: false) }

    private func load(_ url: URL, isLeft: Bool) {
        do {
            let info = try FileInfo.load(from: url)
            if isLeft { leftFile = info } else { rightFile = info }
            errorMessage = nil
            recompute()
        } catch {
            errorMessage = "Failed to read \(url.lastPathComponent): \(error.localizedDescription)"
        }
    }

    func reload() {
        if let l = leftFile?.url { load(l, isLeft: true) }
        if let r = rightFile?.url { load(r, isLeft: false) }
    }

    func swap() {
        let l = leftFile
        leftFile = rightFile
        rightFile = l
        recompute()
    }

    func recompute() {
        guard let l = leftFile, let r = rightFile else {
            rows = []
            diffRowIndices = []
            return
        }
        isLoading = true
        let start = Date()
        rows = DiffBuilder.buildRows(leftText: l.text, rightText: r.text)
        diffRowIndices = rows.indices.filter { rows[$0].kind != .same }
        loadTime = Date().timeIntervalSince(start)
        currentDiffIndex = -1
        isLoading = false
    }

    func nextDiff() -> Int? {
        guard !diffRowIndices.isEmpty else { return nil }
        currentDiffIndex = min(currentDiffIndex + 1, diffRowIndices.count - 1)
        return diffRowIndices[currentDiffIndex]
    }

    func prevDiff() -> Int? {
        guard !diffRowIndices.isEmpty else { return nil }
        currentDiffIndex = max(currentDiffIndex - 1, 0)
        return diffRowIndices[currentDiffIndex]
    }

    /// Copies the right-hand text of a row onto disk on the left side, or
    /// vice versa, mirroring Beyond Compare's per-section "copy to other
    /// side" actions from the toolbar.
    func copyRowRightToLeft(_ row: DiffRow) {
        guard let text = row.right?.text, let url = leftFile?.url else { return }
        applyLineEdit(text, at: row, to: url, isLeft: true)
    }

    func copyRowLeftToRight(_ row: DiffRow) {
        guard let text = row.left?.text, let url = rightFile?.url else { return }
        applyLineEdit(text, at: row, to: url, isLeft: false)
    }

    private func applyLineEdit(_ text: String, at row: DiffRow, to url: URL, isLeft: Bool) {
        // Line-accurate patch: rewrite the target line by its line number
        // within the target file, then reload both sides.
        guard let lineNo = (isLeft ? row.left?.number : row.right?.number) ?? row.right?.number ?? row.left?.number else { return }
        guard let info = isLeft ? leftFile : rightFile else { return }
        var lines = info.text.components(separatedBy: "\n")
        let idx = lineNo - 1
        if idx >= 0, idx < lines.count {
            lines[idx] = text
        } else if idx == lines.count {
            lines.append(text)
        }
        let newText = lines.joined(separator: "\n")
        do {
            try newText.write(to: url, atomically: true, encoding: .utf8)
            reload()
        } catch {
            errorMessage = "Failed to write \(url.lastPathComponent): \(error.localizedDescription)"
        }
    }
}
