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
}
