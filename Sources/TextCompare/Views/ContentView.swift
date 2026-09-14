import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @StateObject private var document = CompareDocument()
    @State private var scrollTarget: UUID?
    @FocusState private var isSearchFieldFocused: Bool

    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                PathBarView(document: document)
                Divider().padding(.top, 6)
                CompareToolbar(document: document, onNext: goNext, onPrev: goPrev)
                Divider()
                if document.isSearchVisible {
                    SearchBarView(document: document, isFieldFocused: $isSearchFieldFocused)
                    Divider()
                }
                CompareView(document: document, scrollTarget: $scrollTarget)
                Divider()
                StatusBarView(document: document)
            }

            // Hidden keyboard-shortcut targets. ⌘A/⌘C are only wired up while
            // the search field isn't focused, so typing in the search box
            // still gets normal text-field select-all/copy behavior.
            Button("") { document.openSearch(); isSearchFieldFocused = true }
                .keyboardShortcut("f", modifiers: .command)
                .hidden()
            if !isSearchFieldFocused {
                Button("") { document.selectAllActiveSide() }
                    .keyboardShortcut("a", modifiers: .command)
                    .hidden()
                Button("") { document.copyActiveSideText() }
                    .keyboardShortcut("c", modifiers: .command)
                    .hidden()
                Button("") { document.pasteActiveSide() }
                    .keyboardShortcut("v", modifiers: .command)
                    .hidden()
            }
        }
        .frame(minWidth: 900, minHeight: 560)
        .onDrop(of: [.fileURL, .plainText], isTargeted: nil) { providers in
            handleDrop(providers)
        }
        .onChange(of: document.isSearchVisible) { isVisible in
            if isVisible { isSearchFieldFocused = true }
        }
    }

    private func goNext() {
        if let idx = document.nextDiff() {
            scrollTarget = document.rows[idx].id
        }
    }

    private func goPrev() {
        if let idx = document.prevDiff() {
            scrollTarget = document.rows[idx].id
        }
    }

    /// Dropping two files (or text selections) onto the window loads them
    /// left/right in the order dropped; dropping one onto an empty side
    /// fills that side. A dropped file URL takes priority; a plain-text
    /// drag with no URL (e.g. a text selection from another app) is loaded
    /// the same way a paste would be.
    private func handleDrop(_ providers: [NSItemProvider]) -> Bool {
        guard !providers.isEmpty else { return false }
        for (index, provider) in providers.enumerated() {
            if provider.canLoadObject(ofClass: URL.self) {
                _ = provider.loadObject(ofClass: URL.self) { url, _ in
                    guard let url else { return }
                    DispatchQueue.main.async {
                        if document.leftFile == nil || (index == 0 && document.rightFile != nil) {
                            document.openLeft(url)
                        } else {
                            document.openRight(url)
                        }
                    }
                }
            } else if provider.canLoadObject(ofClass: NSString.self) {
                _ = provider.loadObject(ofClass: NSString.self) { object, _ in
                    guard let text = object as? String else { return }
                    DispatchQueue.main.async {
                        if document.leftFile == nil || (index == 0 && document.rightFile != nil) {
                            document.pasteLeft(text)
                        } else {
                            document.pasteRight(text)
                        }
                    }
                }
            }
        }
        return true
    }
}
