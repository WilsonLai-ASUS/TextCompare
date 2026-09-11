import SwiftUI

/// A Beyond Compare-style find bar: ⌘F opens it, targeting whichever pane
/// was last clicked (`document.activeSide`), with match count + prev/next.
struct SearchBarView: View {
    @ObservedObject var document: CompareDocument
    var isFieldFocused: FocusState<Bool>.Binding

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)

            Text("Find in \(document.activeSide == .left ? "Left" : "Right")")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .fixedSize()

            TextField("Search", text: $document.searchQuery)
                .textFieldStyle(.plain)
                .focused(isFieldFocused)
                .onSubmit { jump(document.searchNext()) }
                .frame(maxWidth: 260)

            Text(matchCountText)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .frame(minWidth: 50, alignment: .leading)

            Button { jump(document.searchPrev()) } label: {
                Image(systemName: "chevron.up")
            }
            .disabled(document.searchMatchRowIDs.isEmpty)
            .keyboardShortcut(.return, modifiers: .shift)

            Button { jump(document.searchNext()) } label: {
                Image(systemName: "chevron.down")
            }
            .disabled(document.searchMatchRowIDs.isEmpty)

            Button {
                document.closeSearch()
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .keyboardShortcut(.escape, modifiers: [])
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private var matchCountText: String {
        guard !document.searchQuery.isEmpty else { return "" }
        guard !document.searchMatchRowIDs.isEmpty else { return "No results" }
        return "\(document.currentSearchMatch + 1) of \(document.searchMatchRowIDs.count)"
    }

    private func jump(_ id: DiffRow.ID?) {
        // Scrolling itself is handled reactively in CompareView by watching
        // document.currentSearchMatch; nothing else to do here.
        _ = id
    }
}
