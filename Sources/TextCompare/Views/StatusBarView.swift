import SwiftUI

struct StatusBarView: View {
    @ObservedObject var document: CompareDocument

    var body: some View {
        HStack(spacing: 12) {
            Text(statusText)
            Spacer()
            if document.loadTime > 0 {
                Text(String(format: "Load time: %.2f s", document.loadTime))
            }
        }
        .font(.system(size: 11))
        .foregroundStyle(.secondary)
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private var statusText: String {
        if let error = document.errorMessage {
            return error
        }
        guard document.leftFile != nil, document.rightFile != nil else {
            return "Open a file on each side to compare"
        }
        if document.isBinaryIdentical {
            return "Binary same"
        }
        let diffCount = document.rows.filter { $0.kind != .same }.count
        return diffCount == 0 ? "Same" : "\(diffCount) difference row(s)"
    }
}
