import Foundation

enum LineEnding: String {
    case lf = "LF (Unix)"
    case crlf = "CRLF (Windows)"
    case cr = "CR (Classic Mac)"
    case unknown = "Unknown"
}

/// Where a pane's content came from: a real file on disk, or text pasted /
/// dropped in directly. A `.pasted` pane has no URL to reload from or write
/// row edits back to.
enum ContentSource {
    case file(URL)
    case pasted(Date)
}

struct FileInfo {
    let source: ContentSource
    let text: String
    let encodingName: String
    let byteSize: Int
    let lineEnding: LineEnding
    let modifiedDate: Date?

    /// Non-nil only for a file-backed pane; kept so existing call sites that
    /// only care about "is there a file here" don't need to switch on `source`.
    var url: URL? {
        if case .file(let url) = source { return url }
        return nil
    }

    var pastedAt: Date? {
        if case .pasted(let date) = source { return date }
        return nil
    }

    static func load(from url: URL) throws -> FileInfo {
        let data = try Data(contentsOf: url)
        let (text, encodingName) = decode(data)
        let attrs = try? FileManager.default.attributesOfItem(atPath: url.path)
        let modified = attrs?[.modificationDate] as? Date

        return FileInfo(
            source: .file(url),
            text: text,
            encodingName: encodingName,
            byteSize: data.count,
            lineEnding: detectLineEnding(data),
            modifiedDate: modified
        )
    }

    /// Builds a `FileInfo` for text pasted or drag-dropped directly, with no
    /// backing file. There's no raw byte stream to BOM-sniff — the string is
    /// already decoded — so encoding is fixed to UTF-8.
    static func fromPasted(_ text: String) -> FileInfo {
        let data = Data(text.utf8)
        return FileInfo(
            source: .pasted(Date()),
            text: text,
            encodingName: "Unicode (UTF-8)",
            byteSize: data.count,
            lineEnding: detectLineEnding(data),
            modifiedDate: nil
        )
    }

    private static func decode(_ data: Data) -> (String, String) {
        // BOM sniffing first, then fall back to UTF-8 / Latin-1.
        if data.starts(with: [0xEF, 0xBB, 0xBF]) {
            return (String(data: data.dropFirst(3), encoding: .utf8) ?? "", "Unicode (UTF-8 BOM)")
        }
        if data.starts(with: [0xFF, 0xFE]) {
            return (String(data: data, encoding: .utf16LittleEndian) ?? "", "Unicode (UTF-16 LE)")
        }
        if data.starts(with: [0xFE, 0xFF]) {
            return (String(data: data, encoding: .utf16BigEndian) ?? "", "Unicode (UTF-16 BE)")
        }
        if let s = String(data: data, encoding: .utf8) {
            return (s, "Unicode (UTF-8)")
        }
        return (String(data: data, encoding: .isoLatin1) ?? "", "Western (ISO Latin 1)")
    }

    private static func detectLineEnding(_ data: Data) -> LineEnding {
        let cr: UInt8 = 0x0D
        let lf: UInt8 = 0x0A
        var i = data.startIndex
        while i < data.endIndex {
            if data[i] == cr {
                let next = data.index(after: i)
                if next < data.endIndex, data[next] == lf {
                    return .crlf
                }
                return .cr
            }
            if data[i] == lf {
                return .lf
            }
            i = data.index(after: i)
        }
        return .unknown
    }
}
