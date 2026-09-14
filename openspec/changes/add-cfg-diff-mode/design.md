## Context

See proposal.md - Why. The current pipeline is:

```
leftFile.text, rightFile.text --> DiffBuilder.buildRows() --> [DiffRow] --> CompareView
                                     (Myers, positional line diff)
```

`DiffRow` / `RowKind` (`same`, `changed`, `added`, `removed`) and every view that consumes them (`DiffRowView`, `CompareView`, `SearchBarView`, `StatusBarView`, the filter/Prev/Next logic in `CompareDocument`) are already agnostic to how rows were produced - they only look at `RowKind` and the two optional `DiffLine`s. This makes CFG mode a matter of swapping the row-builder, not touching the rendering or interaction layer.

## Goals / Non-Goals

**Goals:**
- Reuse `DiffRow`/`RowKind` and every existing view unchanged.
- Make the CFG builder a pure function of `(leftText, rightText) -> [DiffRow]`, parallel to `DiffBuilder.buildRows`, so it can be swapped in via the same `recompute()` path.

**Non-Goals:**
- No section/INI (`[header]`) awareness - keys are treated as one flat namespace.
- No configurable parsing rules (comment prefixes, trimming behavior) in this change - the rules below are fixed for v1.
- No persistence of CFG mode across app restarts or between different file pairs beyond the current session.

## Decisions

**Row builder selection lives in `CompareDocument`, not in `DiffBuilder`.**
Add `@Published var isCfgMode = false` to `CompareDocument`. `recompute()` picks `KeyValueDiffBuilder.buildRows` vs `DiffBuilder.buildRows` based on `isCfgMode`. Toggling the CFG button flips `isCfgMode` and calls `recompute()`. Alternative considered: branch inside `DiffBuilder` itself - rejected because `DiffBuilder` is a generic positional-line-diff engine and mixing a key-based mode into it would conflate two unrelated algorithms in one type.

**New `KeyValueDiffBuilder` type, parallel to `DiffBuilder`.**
Lives alongside `DiffBuilder` (e.g. in `Sources/TextCompare/Models/DiffTypes.swift` or its own file). Its `buildRows(leftText:rightText:) -> [DiffRow]`:
1. Parses each file's lines into an ordered `[(key: String, value: String, lineNumber: Int)]`, skipping blank lines and lines with no `=`.
2. Folds each side's array into `[String: (value: String, lineNumber: Int)]`, keeping the last occurrence when a key repeats (later entries overwrite earlier ones during the fold).
3. Takes the union of both sides' keys, sorted alphabetically.
4. For each key, builds a `DiffRow` with `kind` per the classification rules in specs/config-diff/spec.md, using each side's original line number (for the gutter) when present, or `nil` for the missing side.
5. For `changed` rows, reuses `DiffBuilder`'s existing private `intralineHighlights` character diff (promoted to `internal` or duplicated as a small shared helper) so the differing value characters are highlighted exactly like a positional "changed" row today - no new highlighting logic needed.

Alternative considered: normalize both sides' value comparison (trim) before deciding `changed` vs `same` - rejected per the confirmed requirement that value comparison is exact and untrimmed, so whitespace-only differences do surface as `changed` and get highlighted (which is also what the reused intraline diff will naturally show).

**Key/value split: first `=` only.**
`key = line.prefix(upTo: firstEquals).trimmed`, `value = line.suffix(after: firstEquals)` (no trim). This is a `Swift` string split with `maxSplits: 1`, so values containing `=` (URLs, base64, etc.) stay intact. Alternative considered (reject lines with more than one `=`) was ruled out per the confirmed decision - it would incorrectly flag common real-world values as unparseable.

**Toggle button placement and state.**
Add a `Button` in `CompareToolbar` next to the existing "Find" button, bound to `document.isCfgMode`, styled as pressed/active when on (mirroring how the segmented filter `Picker` already communicates active state). No new keyboard shortcut is introduced in this change.

## Risks / Trade-offs

- [Large files with many unique keys re-sort on every recompute] -> Sorting is O(n log n) over the key union, which is negligible next to the existing Myers diff cost already paid for positional mode; no separate mitigation needed.
- [Files that are not actually `key=value` (e.g. arbitrary prose) produce an empty or near-empty CFG view, since non-matching lines are silently skipped] -> Acceptable for v1: CFG mode is an opt-in toggle the user chooses only for config-shaped files; no error state is introduced for "this doesn't look like a config file."
- [Reusing `DiffBuilder`'s private `intralineHighlights` requires loosening its access level] -> Low risk, purely an access-modifier change; no behavior change to existing positional diffs.
