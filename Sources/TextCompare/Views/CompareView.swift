import SwiftUI

/// The dual-pane diff body. Both sides live in a single ScrollView so they
/// scroll in perfect lock-step, mirroring Beyond Compare's synced panes.
struct CompareView: View {
    @ObservedObject var document: CompareDocument
    /// Set by diff Prev/Next navigation; also drives the blue "current diff" bar.
    @Binding var scrollTarget: UUID?

    private var currentSearchMatchID: DiffRow.ID? {
        document.searchMatchRowIDs.indices.contains(document.currentSearchMatch)
            ? document.searchMatchRowIDs[document.currentSearchMatch]
            : nil
    }

    var body: some View {
        // Diffing needs both sides; while either is still empty, show a
        // permanent left/right split instead of a blank canvas, so it's
        // clear which side is active (and will receive a paste) and any
        // content already on one side is actually visible.
        if document.leftFile == nil || document.rightFile == nil {
            pendingSplitView
        } else {
            diffRowsView
        }
    }

    private var diffRowsView: some View {
        ScrollViewReader { proxy in
            ScrollView(.vertical) {
                LazyVStack(spacing: 0) {
                    ForEach(document.visibleRows) { row in
                        DiffRowView(
                            row: row,
                            isCurrentDiff: row.id == scrollTarget,
                            activeSide: document.activeSide,
                            searchQuery: document.searchQuery,
                            isCurrentSearchMatch: row.id == currentSearchMatchID,
                            isSelectAllActive: document.isSelectAllActive,
                            onActivateSide: { document.activeSide = $0 }
                        )
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .onChange(of: scrollTarget) { newValue in
                guard let newValue else { return }
                withAnimation(.easeInOut(duration: 0.15)) {
                    proxy.scrollTo(newValue, anchor: .center)
                }
            }
            .onChange(of: currentSearchMatchID) { newValue in
                guard let newValue else { return }
                withAnimation(.easeInOut(duration: 0.15)) {
                    proxy.scrollTo(newValue, anchor: .center)
                }
            }
        }
        .background(Color(nsColor: .textBackgroundColor))
    }

    private var pendingSplitView: some View {
        HStack(spacing: 0) {
            pendingPane(for: document.leftFile, side: .left)
            Divider()
            pendingPane(for: document.rightFile, side: .right)
        }
        .background(Color(nsColor: .textBackgroundColor))
    }

    private func pendingPane(for file: FileInfo?, side: PaneSide) -> some View {
        ScrollView(.vertical) {
            if let file, !file.text.isEmpty {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(file.text.components(separatedBy: "\n").enumerated()), id: \.offset) { index, line in
                        HStack(alignment: .top, spacing: 8) {
                            Text("\(index + 1)")
                                .font(.system(.body, design: .monospaced))
                                .foregroundStyle(.secondary)
                                .frame(width: 44, alignment: .trailing)
                            Text(line)
                                .font(.system(.body, design: .monospaced))
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .textSelection(.enabled)
                        }
                        .padding(.horizontal, 6)
                        .padding(.vertical, 1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            } else {
                VStack {
                    Spacer(minLength: 24)
                    Text("Click here, then ⌘V to paste — or open/drop a file")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 12)
                    Spacer(minLength: 24)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(document.activeSide == side ? Color.accentColor.opacity(0.06) : Color.clear)
        .contentShape(Rectangle())
        .onTapGesture { document.activeSide = side }
    }
}
