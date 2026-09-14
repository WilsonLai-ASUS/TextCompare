import SwiftUI

/// Top action bar: filter modes plus the navigation/copy/swap/reload
/// actions, modeled after Beyond Compare's Home/All/Diffs/Same/Next
/// Section/Prev Section/Swap/Reload row.
struct CompareToolbar: View {
    @ObservedObject var document: CompareDocument
    let onNext: () -> Void
    let onPrev: () -> Void

    var body: some View {
        HStack(spacing: 6) {
            Picker("", selection: $document.filter) {
                ForEach(FilterMode.allCases, id: \.self) { mode in
                    Text(mode.rawValue).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            .frame(width: 220)

            Divider().frame(height: 18)

            Button(action: onPrev) {
                Label("Prev", systemImage: "chevron.up")
            }
            Button(action: onNext) {
                Label("Next", systemImage: "chevron.down")
            }

            Divider().frame(height: 18)

            Button {
                document.swap()
            } label: {
                Label("Swap", systemImage: "arrow.left.arrow.right")
            }

            Button {
                document.reload()
            } label: {
                Label("Reload", systemImage: "arrow.clockwise")
            }

            Divider().frame(height: 18)

            Button {
                document.openSearch()
            } label: {
                Label("Find", systemImage: "magnifyingglass")
            }

            Button {
                document.isCfgMode.toggle()
            } label: {
                Label("CFG", systemImage: "list.bullet.rectangle")
            }
            .buttonStyle(.bordered)
            .tint(document.isCfgMode ? Color.accentColor : nil)

            Spacer()
        }
        .labelStyle(.titleAndIcon)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
    }
}
