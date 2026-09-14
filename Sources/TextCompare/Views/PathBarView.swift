import SwiftUI
import AppKit

/// The pair of file path fields + browse buttons at the top, plus the
/// per-file info strip (date, size, encoding) shown beneath them.
struct PathBarView: View {
    @ObservedObject var document: CompareDocument

    var body: some View {
        VStack(spacing: 4) {
            HStack(spacing: 8) {
                pathField(for: document.leftFile, pick: pickLeft, paste: document.pasteLeftFromClipboard, isActive: document.activeSide == .left)
                    .onTapGesture { document.activeSide = .left }
                pathField(for: document.rightFile, pick: pickRight, paste: document.pasteRightFromClipboard, isActive: document.activeSide == .right)
                    .onTapGesture { document.activeSide = .right }
            }
            HStack(spacing: 8) {
                infoStrip(for: document.leftFile)
                infoStrip(for: document.rightFile)
            }
        }
        .padding(.horizontal, 10)
        .padding(.top, 8)
    }

    private func pathField(for file: FileInfo?, pick: @escaping () -> Void, paste: @escaping () -> Void, isActive: Bool) -> some View {
        HStack(spacing: 4) {
            Text(displayPath(for: file))
                .font(.system(size: 12, design: .monospaced))
                .lineLimit(1)
                .truncationMode(.head)
                .foregroundStyle(file == nil ? .secondary : .primary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 3)
                .padding(.horizontal, 6)
                .background(RoundedRectangle(cornerRadius: 4).fill(Color(nsColor: .controlBackgroundColor)))
                .overlay(
                    RoundedRectangle(cornerRadius: 4)
                        .strokeBorder(isActive ? Color.accentColor.opacity(0.8) : Color.clear, lineWidth: 1.5)
                )
            Button(action: pick) {
                Image(systemName: "folder")
            }
            .buttonStyle(.bordered)
            Button(action: paste) {
                Image(systemName: "doc.on.clipboard")
            }
            .buttonStyle(.bordered)
            .help("Paste text from clipboard")
        }
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
    }

    private func displayPath(for file: FileInfo?) -> String {
        guard let file else { return "(no file)" }
        return file.url?.path ?? "(Pasted text)"
    }

    private func infoStrip(for file: FileInfo?) -> some View {
        HStack(spacing: 10) {
            if let file {
                Text(dateOrPasteTime(for: file))
                Text("\(file.byteSize) bytes")
                Text(file.encodingName)
                Text(file.lineEnding.rawValue)
            } else {
                Text("—")
            }
        }
        .font(.system(size: 11))
        .foregroundStyle(.secondary)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func dateOrPasteTime(for file: FileInfo) -> String {
        if let pastedAt = file.pastedAt {
            return "Pasted at \(Self.timeFormatter.string(from: pastedAt))"
        }
        return file.modifiedDate.map(Self.dateFormatter.string) ?? ""
    }

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .medium
        f.timeStyle = .medium
        return f
    }()

    private static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm:ss"
        return f
    }()

    private func pickLeft() { pickFile { document.openLeft($0) } }
    private func pickRight() { pickFile { document.openRight($0) } }

    private func pickFile(_ completion: @escaping (URL) -> Void) {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.canChooseFiles = true
        if panel.runModal() == .OK, let url = panel.url {
            completion(url)
        }
    }
}
