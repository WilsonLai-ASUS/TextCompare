import Foundation

enum LineEnding: String {
    case lf = "LF (Unix)"
    case crlf = "CRLF (Windows)"
    case cr = "CR (Classic Mac)"
    case unknown = "Unknown"
}

struct FileInfo {
    let url: URL
    let text: String
    let encodingName: String
    let byteSize: Int
    let lineEnding: LineEnding
    let modifiedDate: Date?

    static func load(from url: URL) throws -> FileInfo {
        let data = try Data(contentsOf: url)
        let (text, encodingName) = decode(data)
        let attrs = try? FileManager.default.attributesOfItem(atPath: url.path)
        let modified = attrs?[.modificationDate] as? Date

        return FileInfo(
            url: url,
            text: text,
            encodingName: encodingName,
            byteSize: data.count,
            lineEnding: detectLineEnding(data),
            modifiedDate: modified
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
