import XCTest
@testable import TextCompare

@MainActor
final class CompareDocumentCfgModeTests: XCTestCase {

    private func writeTempFile(_ contents: String) throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("txt")
        try contents.write(to: url, atomically: true, encoding: .utf8)
        return url
    }

    func testTogglingCfgModeChangesRowsForReorderedKeys() throws {
        let leftURL = try writeTempFile("a=1\nb=2")
        let rightURL = try writeTempFile("b=2\na=1")
        defer {
            try? FileManager.default.removeItem(at: leftURL)
            try? FileManager.default.removeItem(at: rightURL)
        }

        let document = CompareDocument()
        document.openLeft(leftURL)
        document.openRight(rightURL)

        // Positional diff: the reordered lines are not all reported as "same".
        XCTAssertTrue(document.rows.contains { $0.kind != .same })

        document.isCfgMode = true
        // Key-based diff: same keys/values, only reordered -> everything matches.
        XCTAssertEqual(document.rows.count, 2)
        XCTAssertTrue(document.rows.allSatisfy { $0.kind == .same })

        document.isCfgMode = false
        // Toggling back off restores the positional diff.
        XCTAssertTrue(document.rows.contains { $0.kind != .same })
    }
}
