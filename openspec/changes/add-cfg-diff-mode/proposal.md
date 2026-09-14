## Why

The existing diff engine compares files line-by-line at fixed positions (Myers diff), which is the wrong model for `key=value` config files: two files can hold the same set of keys in a different order, and a positional diff will report wholesale "changed"/"removed"/"added" lines even when nothing meaningful differs. Users comparing config dumps (e.g. router NVRAM exports) need to know which keys are missing on one side or hold a different value, independent of line order.

## What Changes

- Add a "CFG" toggle button next to the existing "Find" button in `CompareToolbar`.
- When CFG mode is active, rows are built by parsing both files as `key=value` lines and pairing lines by key instead of by position:
  - Key exists only on the left -> rendered as `removed` (existing red/gray styling).
  - Key exists only on the right -> rendered as `added` (existing green/gray styling).
  - Key exists on both sides with a different value -> rendered as `changed` (existing yellow styling, with intraline highlighting on the differing value characters).
  - Key exists on both sides with an identical value -> rendered as `same`.
- Rows are sorted alphabetically by key when CFG mode is active.
- Parsing rules for CFG mode:
  - A line is split on its first `=`; everything before is the key (trimmed), everything after is the value (kept as-is, including any further `=` characters).
  - Value comparison is exact, character-for-character (no trimming).
  - Blank lines and lines with no `=` are skipped (not shown as rows).
  - If a key appears more than once within the same file, the last occurrence wins.
- CFG mode reuses the existing dual-pane rendering, search (⌘F), filter (All/Diffs/Same), Prev/Next diff navigation, and status bar — no new screen or window.
- Toggling CFG off restores the standard positional line diff.

## Capabilities

### New Capabilities
- `config-diff`: Key-based comparison mode for `key=value` text files, toggled via a CFG button, reusing the existing diff row rendering pipeline.

### Modified Capabilities
(none — no existing specs in this project yet)

## Impact

- `Sources/TextCompare/Views/CompareToolbar.swift`: add the CFG toggle button.
- `Sources/TextCompare/Models/CompareDocument.swift`: track CFG mode state and select which row-builder to use.
- New key-value diff builder (parallel to `DiffBuilder` in `Sources/TextCompare/Models/DiffTypes.swift`) that parses `key=value` lines and pairs rows by key instead of position.
- No changes needed to `DiffRowView.swift`, `CompareView.swift`, `SearchBarView.swift`, or `StatusBarView.swift` — they already operate on `DiffRow`/`RowKind` and are agnostic to how rows were built.
