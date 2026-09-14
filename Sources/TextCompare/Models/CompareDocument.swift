import Foundation
import Combine
import AppKit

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
    /// CFG mode: compare `key=value` lines by key instead of by line
    /// position, so reordered keys aren't reported as spurious diffs.
    @Published var isCfgMode: Bool = false {
        didSet { recompute() }
    }
    @Published var currentDiffIndex: Int = -1
    @Published var isLoading = false
    @Published var loadTime: TimeInterval = 0
    @Published var errorMessage: String?

    /// The pane the user last clicked into — search, select-all, and copy
    /// all target this side, mirroring Beyond Compare's active-pane model.
    @Published var activeSide: PaneSide = .left {
        didSet {
            isSelectAllActive = false
            refreshSearchMatches()
        }
    }

    @Published var isSearchVisible = false
    @Published var searchQuery = "" {
        didSet { refreshSearchMatches() }
    }
    @Published var searchMatchRowIDs: [DiffRow.ID] = []
    @Published var currentSearchMatch: Int = -1
    @Published var isSelectAllActive = false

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

    /// Reload only touches file-backed sides — `FileInfo.url` is nil for a
    /// pasted side, so it's skipped here for free.
    func reload() {
        if let l = leftFile?.url { load(l, isLeft: true) }
        if let r = rightFile?.url { load(r, isLeft: false) }
    }

    // MARK: - Paste (button, Cmd+V, drag-drop of plain text)

    func pasteLeft(_ text: String) { paste(text, isLeft: true) }
    func pasteRight(_ text: String) { paste(text, isLeft: false) }

    /// Entry point for the path bar's paste button.
    func pasteLeftFromClipboard() { pasteFromClipboard(isLeft: true) }
    func pasteRightFromClipboard() { pasteFromClipboard(isLeft: false) }

    /// Entry point for Cmd+V, mirroring the activeSide-targeted
    /// Cmd+A/Cmd+C/Cmd+F shortcuts.
    func pasteActiveSide() { pasteFromClipboard(isLeft: activeSide == .left) }

    private func pasteFromClipboard(isLeft: Bool) {
        guard let text = NSPasteboard.general.string(forType: .string) else { return }
        paste(text, isLeft: isLeft)
    }

    private func paste(_ text: String, isLeft: Bool) {
        let info = FileInfo.fromPasted(text)
        if isLeft { leftFile = info } else { rightFile = info }
        errorMessage = nil
        recompute()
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
        rows = isCfgMode
            ? KeyValueDiffBuilder.buildRows(leftText: l.text, rightText: r.text)
            : DiffBuilder.buildRows(leftText: l.text, rightText: r.text)
        diffRowIndices = rows.indices.filter { rows[$0].kind != .same }
        loadTime = Date().timeIntervalSince(start)
        currentDiffIndex = -1
        isLoading = false
        refreshSearchMatches()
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
        guard let text = row.right?.text, leftFile != nil else { return }
        applyLineEdit(text, at: row, isLeft: true)
    }

    func copyRowLeftToRight(_ row: DiffRow) {
        guard let text = row.left?.text, rightFile != nil else { return }
        applyLineEdit(text, at: row, isLeft: false)
    }

    // MARK: - Search (⌘F), targeting whichever pane was last clicked

    func openSearch() {
        isSearchVisible = true
    }

    func closeSearch() {
        isSearchVisible = false
        searchQuery = ""
        searchMatchRowIDs = []
        currentSearchMatch = -1
    }

    private func refreshSearchMatches() {
        guard isSearchVisible, !searchQuery.isEmpty else {
            searchMatchRowIDs = []
            currentSearchMatch = -1
            return
        }
        let side = activeSide
        searchMatchRowIDs = rows.compactMap { row in
            let line = side == .left ? row.left : row.right
            guard let text = line?.text, text.range(of: searchQuery, options: .caseInsensitive) != nil else { return nil }
            return row.id
        }
        currentSearchMatch = searchMatchRowIDs.isEmpty ? -1 : 0
    }

    /// Returns the row id to scroll to, or nil if there are no matches.
    func searchNext() -> DiffRow.ID? {
        guard !searchMatchRowIDs.isEmpty else { return nil }
        currentSearchMatch = (currentSearchMatch + 1) % searchMatchRowIDs.count
        return searchMatchRowIDs[currentSearchMatch]
    }

    func searchPrev() -> DiffRow.ID? {
        guard !searchMatchRowIDs.isEmpty else { return nil }
        currentSearchMatch = (currentSearchMatch - 1 + searchMatchRowIDs.count) % searchMatchRowIDs.count
        return searchMatchRowIDs[currentSearchMatch]
    }

    // MARK: - Select All (⌘A) / Copy (⌘C), targeting the active pane

    func selectAllActiveSide() {
        guard (activeSide == .left ? leftFile : rightFile) != nil else { return }
        isSelectAllActive = true
    }

    func copyActiveSideText() {
        let text = (activeSide == .left ? leftFile?.text : rightFile?.text) ?? ""
        guard !text.isEmpty else { return }
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
    }

    private func applyLineEdit(_ text: String, at row: DiffRow, isLeft: Bool) {
        // Line-accurate patch: rewrite the target line by its line number
        // within the target side's text.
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

        switch info.source {
        case .file(let url):
            do {
                try newText.write(to: url, atomically: true, encoding: .utf8)
                reload()
            } catch {
                errorMessage = "Failed to write \(url.lastPathComponent): \(error.localizedDescription)"
            }
        case .pasted:
            // No file to write back to — just update the in-memory text and
            // re-diff. The paste timestamp is preserved (not reset via
            // `.fromPasted`) by copying `info` with only `text`/`byteSize`
            // changed.
            let updated = FileInfo(
                source: info.source,
                text: newText,
                encodingName: info.encodingName,
                byteSize: Data(newText.utf8).count,
                lineEnding: info.lineEnding,
                modifiedDate: info.modifiedDate
            )
            if isLeft { leftFile = updated } else { rightFile = updated }
            recompute()
        }
    }
}
