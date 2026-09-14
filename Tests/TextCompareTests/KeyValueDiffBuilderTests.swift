import XCTest
@testable import TextCompare

final class KeyValueDiffBuilderTests: XCTestCase {

    // MARK: - Parsing (tasks 1.1, 1.2)

    func testParsesNormalLine() {
        let result = KeyValueDiffBuilder.parse("wl0.7_ssid=ASUS_Guest7")
        XCTAssertEqual(result["wl0.7_ssid"]?.value, "ASUS_Guest7")
    }

    func testParsesEmptyValue() {
        let result = KeyValueDiffBuilder.parse("wl0.7_sched_v2=")
        XCTAssertEqual(result["wl0.7_sched_v2"]?.value, "")
    }

    func testParsesValueContainingEqualsSign() {
        let result = KeyValueDiffBuilder.parse("redirect=http://a.com?x=1")
        XCTAssertEqual(result["redirect"]?.value, "http://a.com?x=1")
    }

    func testSkipsBlankLines() {
        let result = KeyValueDiffBuilder.parse("a=1\n\nb=2")
        XCTAssertEqual(result.count, 2)
        XCTAssertEqual(result["a"]?.value, "1")
        XCTAssertEqual(result["b"]?.value, "2")
    }

    func testSkipsLinesWithNoEqualsSign() {
        let result = KeyValueDiffBuilder.parse("a=1\nnot a kv line\nb=2")
        XCTAssertEqual(result.count, 2)
        XCTAssertNil(result["not a kv line"])
    }

    func testStripsTrailingCarriageReturnFromCRLFLines() {
        let result = KeyValueDiffBuilder.parse("a=1\r\nb=2\r\n")
        XCTAssertEqual(result["a"]?.value, "1")
        XCTAssertEqual(result["b"]?.value, "2")
    }

    func testCRLFFileComparedAgainstLFFileWithSameValuesIsSame() {
        let rows = KeyValueDiffBuilder.buildRows(leftText: "a=1\r\nb=2\r\n", rightText: "a=1\nb=2\n")
        XCTAssertEqual(rows.count, 2)
        XCTAssertTrue(rows.allSatisfy { $0.kind == .same })
    }

    func testDuplicateKeyLastOccurrenceWins() {
        let result = KeyValueDiffBuilder.parse("a=1\na=2")
        XCTAssertEqual(result["a"]?.value, "2")
        XCTAssertEqual(result["a"]?.lineNumber, 2)
    }

    // MARK: - Row building (task 2.1)

    func testKeyOnlyOnLeftIsRemoved() {
        let rows = KeyValueDiffBuilder.buildRows(leftText: "a=1", rightText: "")
        XCTAssertEqual(rows.count, 1)
        XCTAssertEqual(rows[0].kind, .removed)
        XCTAssertEqual(rows[0].left?.text, "a=1")
        XCTAssertNil(rows[0].right)
    }

    func testKeyOnlyOnRightIsAdded() {
        let rows = KeyValueDiffBuilder.buildRows(leftText: "", rightText: "a=1")
        XCTAssertEqual(rows.count, 1)
        XCTAssertEqual(rows[0].kind, .added)
        XCTAssertNil(rows[0].left)
        XCTAssertEqual(rows[0].right?.text, "a=1")
    }

    func testSameKeyDifferentValueIsChanged() {
        let rows = KeyValueDiffBuilder.buildRows(leftText: "a=1", rightText: "a=2")
        XCTAssertEqual(rows.count, 1)
        XCTAssertEqual(rows[0].kind, .changed)
    }

    func testSameKeySameValueIsSame() {
        let rows = KeyValueDiffBuilder.buildRows(leftText: "a=1", rightText: "a=1")
        XCTAssertEqual(rows.count, 1)
        XCTAssertEqual(rows[0].kind, .same)
    }

    func testReorderedKeysAcrossFilesProduceNoSpuriousDiffs() {
        let left = "a=1\nb=2\nc=3"
        let right = "c=3\na=1\nb=2"
        let rows = KeyValueDiffBuilder.buildRows(leftText: left, rightText: right)
        XCTAssertEqual(rows.count, 3)
        XCTAssertTrue(rows.allSatisfy { $0.kind == .same })
        XCTAssertEqual(rows.map { $0.left?.text }, ["a=1", "b=2", "c=3"])
    }

    func testRowsAreSortedAlphabeticallyByKey() {
        let left = "z=1\na=2\nm=3"
        let right = "z=1\na=2\nm=3"
        let rows = KeyValueDiffBuilder.buildRows(leftText: left, rightText: right)
        XCTAssertEqual(rows.map { $0.left?.text }, ["a=2", "m=3", "z=1"])
    }

    // MARK: - Intraline highlighting (task 2.2)

    func testChangedRowHighlightsOnlyWithinValuePortion() {
        let rows = KeyValueDiffBuilder.buildRows(leftText: "name=Alice", rightText: "name=Alicia")
        let row = rows[0]
        XCTAssertEqual(row.kind, .changed)

        // "name=" is 5 characters; every highlight range on either side
        // must start at or after that offset, never inside the key.
        let leftText = row.left!.text
        let keyPrefixEnd = leftText.index(leftText.startIndex, offsetBy: 5)
        for span in row.left!.highlights {
            XCTAssertTrue(span.range.lowerBound >= keyPrefixEnd)
        }

        let rightText = row.right!.text
        let rightKeyPrefixEnd = rightText.index(rightText.startIndex, offsetBy: 5)
        for span in row.right!.highlights {
            XCTAssertTrue(span.range.lowerBound >= rightKeyPrefixEnd)
        }
        XCTAssertFalse(row.right!.highlights.isEmpty)
    }
}
