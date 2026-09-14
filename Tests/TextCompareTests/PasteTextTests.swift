import XCTest
@testable import TextCompare

@MainActor
final class PasteTextTests: XCTestCase {

    private func writeTempFile(_ contents: String) throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("txt")
        try contents.write(to: url, atomically: true, encoding: .utf8)
        return url
    }

    // MARK: - FileInfo.fromPasted

    func testFromPastedDetectsLFLineEnding() {
        let info = FileInfo.fromPasted("a\nb\nc")
        XCTAssertEqual(info.lineEnding, .lf)
        XCTAssertEqual(info.byteSize, Data("a\nb\nc".utf8).count)
        XCTAssertEqual(info.encodingName, "Unicode (UTF-8)")
        XCTAssertNil(info.url)
        XCTAssertNotNil(info.pastedAt)
    }

    func testFromPastedDetectsCRLFLineEnding() {
        let info = FileInfo.fromPasted("a\r\nb\r\n")
        XCTAssertEqual(info.lineEnding, .crlf)
    }

    // MARK: - CompareDocument.pasteLeft/pasteRight

    func testPasteLeftPopulatesLeftFileWithNoURLAndRecomputesDiff() {
        let document = CompareDocument()
        document.pasteRight("a\nb")
        document.pasteLeft("a\nx")

        XCTAssertNotNil(document.leftFile)
        XCTAssertNil(document.leftFile?.url)
        XCTAssertTrue(document.rows.contains { $0.kind != .same })
    }

    func testPasteActiveSideDoesNothingWhenClipboardHasNoText() {
        // NSPasteboard.general can't be stubbed; clear it so the
        // no-text-on-clipboard case is deterministic.
        NSPasteboard.general.clearContents()

        let document = CompareDocument()
        document.pasteActiveSide()

        XCTAssertNil(document.leftFile)
        XCTAssertNil(document.rightFile)
    }

    // MARK: - reload() skips pasted sides

    func testReloadSkipsPastedSideButReloadsFileBackedSide() throws {
        let leftURL = try writeTempFile("original")
        defer { try? FileManager.default.removeItem(at: leftURL) }

        let document = CompareDocument()
        document.openLeft(leftURL)
        document.pasteRight("pasted content")

        try "changed".write(to: leftURL, atomically: true, encoding: .utf8)
        document.reload()

        XCTAssertEqual(document.leftFile?.text, "changed")
        XCTAssertEqual(document.rightFile?.text, "pasted content")
    }

    // MARK: - Row copy into a pasted side updates memory only

    func testCopyRowIntoPastedSideUpdatesTextWithoutWritingDisk() {
        let document = CompareDocument()
        document.pasteLeft("a\nb")
        document.pasteRight("a\nX")

        let pastedAtBefore = document.leftFile?.pastedAt

        guard let row = document.rows.first(where: { $0.kind != .same }) else {
            return XCTFail("Expected a changed row between \"a\\nb\" and \"a\\nX\"")
        }
        document.copyRowRightToLeft(row)

        XCTAssertEqual(document.leftFile?.text, "a\nX")
        XCTAssertNil(document.leftFile?.url)
        XCTAssertEqual(document.leftFile?.pastedAt, pastedAtBefore)
    }
}
