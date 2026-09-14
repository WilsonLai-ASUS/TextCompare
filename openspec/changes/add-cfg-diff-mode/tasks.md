## 0. Test Infrastructure

- [x] 0.1 Add a `TextCompareTests` XCTest target to `project.yml` and regenerate `TextCompare.xcodeproj` via `xcodegen generate`, and verify `xcodebuild test` runs (even with zero tests) against the new target.

## 1. Key-Value Parsing

- [x] 1.1 Implement a `key=value` line parser (split on first `=`, trim key, keep value as-is; skip blank lines and lines with no `=`) and verify with unit tests covering: normal line, empty value (`k=`), value containing `=` (e.g. a URL), blank line, line with no `=`.
- [x] 1.2 Implement last-occurrence-wins folding of a file's parsed entries into a `[String: (value: String, lineNumber: Int)]` map and verify with a unit test where a key appears twice with different values.

## 2. Key-Based Row Builder

- [x] 2.1 Implement `KeyValueDiffBuilder.buildRows(leftText:rightText:) -> [DiffRow]`: union of both sides' keys sorted alphabetically, classified into `removed`/`added`/`changed`/`same` per specs/config-diff/spec.md, and verify with unit tests covering all four classifications plus reordered keys across the two sides.
- [x] 2.2 Reuse the existing intraline character-diff helper for `changed` rows so the differing value characters are highlighted, and verify with a unit test asserting highlight ranges land only within the value portion of a changed row.

## 3. Toggle Wiring

- [x] 3.1 Add `isCfgMode` state to `CompareDocument` and branch `recompute()` between `DiffBuilder.buildRows` and `KeyValueDiffBuilder.buildRows`, and verify by toggling the flag in a test and asserting `rows` changes accordingly for the same input text.
- [x] 3.2 Add the "CFG" toggle button to `CompareToolbar` next to "Find", bound to `document.isCfgMode`, styled as active/pressed when on, and verify by building the app and confirming the button toggles state on click. (Build verified; click-through not yet confirmed — see note below.)

## 4. Manual Verification

- [ ] 4.1 Load two sample `key=value` files with reordered keys, a key-only-on-left, a key-only-on-right, and a same-key-different-value pair; enable CFG mode and verify the four cases render with the expected colors and alphabetical ordering.
- [ ] 4.2 With CFG mode active, verify Find, the All/Diffs/Same filter, and Prev/Next diff navigation all continue to operate correctly on the key-based rows.
- [ ] 4.3 Toggle CFG mode off and verify the view reverts to the standard positional line diff for the same files.
