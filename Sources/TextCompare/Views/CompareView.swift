import SwiftUI

/// The dual-pane diff body. Both sides live in a single ScrollView so they
/// scroll in perfect lock-step, mirroring Beyond Compare's synced panes.
struct CompareView: View {
    @ObservedObject var document: CompareDocument
    @Binding var scrollTarget: UUID?

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.vertical) {
                LazyVStack(spacing: 0) {
                    ForEach(document.visibleRows) { row in
                        DiffRowView(row: row, isCurrent: row.id == scrollTarget)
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
        }
        .background(Color(nsColor: .textBackgroundColor))
    }
}
