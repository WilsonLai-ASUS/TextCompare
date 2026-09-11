import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @StateObject private var document = CompareDocument()
    @State private var scrollTarget: UUID?

    var body: some View {
        VStack(spacing: 0) {
            PathBarView(document: document)
            Divider().padding(.top, 6)
            CompareToolbar(document: document, onNext: goNext, onPrev: goPrev)
            Divider()
            CompareView(document: document, scrollTarget: $scrollTarget)
            Divider()
            StatusBarView(document: document)
        }
        .frame(minWidth: 900, minHeight: 560)
        .onDrop(of: [.fileURL], isTargeted: nil) { providers in
            handleDrop(providers)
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

    /// Dropping two files onto the window loads them left/right in the
    /// order dropped; dropping one onto an empty side fills that side.
    private func handleDrop(_ providers: [NSItemProvider]) -> Bool {
        guard !providers.isEmpty else { return false }
        for (index, provider) in providers.enumerated() {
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
        }
        return true
    }
}
