## Context

See proposal.md - Why/What Changes. The relevant current state:

- `FileInfo` ([Sources/TextCompare/Utilities/FileInspector.swift](../../../Sources/TextCompare/Utilities/FileInspector.swift))
  has a non-optional `url: URL`, and every field (`text`, `encodingName`,
  `byteSize`, `lineEnding`, `modifiedDate`) is derived from reading that
  URL's bytes off disk.
- `CompareDocument` ([Sources/TextCompare/Models/CompareDocument.swift](../../../Sources/TextCompare/Models/CompareDocument.swift))
  reads `leftFile?.url`/`rightFile?.url` directly in `reload()` and in
  the row-copy path (`applyLineEdit`, which writes the edited line back
  to that URL on disk).
- `PathBarView` displays `file?.url.path` and offers only a folder-picker
  button per side.
- `ContentView.handleDrop` only registers for `.fileURL` and loads
  dropped items as `URL`.
- `CompareDocument` already has an `activeSide` concept that Cmd+A/Cmd+C/
  Cmd+F all target ([CompareDocument.swift:28-35](../../../Sources/TextCompare/Models/CompareDocument.swift#L28-L35)),
  wired as hidden keyboard-shortcut buttons in `ContentView`.

## Goals / Non-Goals

**Goals:**
- Represent "this pane has no backing file" as a real, exhaustively-
  checked model state, not an ad hoc nil/URL check scattered per call
  site.
- Reuse the existing `activeSide` plumbing for the Cmd+V entry point,
  rather than inventing a parallel targeting mechanism.

**Non-Goals:**
- No change to the diff algorithm, row alignment, or encoding/BOM
  detection used for file-loaded content — pasted content only adds a
  second, simpler derivation path (no BOM sniffing needed, since
  `NSPasteboard`/dropped text already arrives as a decoded `String`).
- No size guard on pasted/dropped text — file loading has none today
  either, so this doesn't introduce a new risk class.

## Decisions

**Model "no backing file" with an enum, not `url: URL?`.**
Add `enum ContentSource { case file(URL); case pasted(Date) }` and store
`let source: ContentSource` on `FileInfo` instead of `let url: URL`.
Every call site that cares (`reload()`, `applyLineEdit`, `PathBarView`)
switches on `source` and the compiler forces both cases to be handled —
an optional `url: URL?` would let a call site silently do the wrong
thing by force-unwrapping or by forgetting the nil check. Keep a
computed `var url: URL? { if case .file(let u) = source { u } else { nil } }`
on `FileInfo` so existing reads that only care about presence-of-a-file
(e.g. `isBinaryIdentical`'s byte-size compare) don't need to change.

**Add a second `FileInfo` factory for pasted text, alongside `FileInfo.load(from:)`.**
`FileInfo.fromPasted(_ text: String) -> FileInfo` computes `byteSize`
from `Data(text.utf8).count`, reuses the existing line-ending scan (over
the UTF-8 bytes of the string) but skips BOM sniffing entirely, fixes
`encodingName` to `"Unicode (UTF-8)"`, and sets `source = .pasted(Date())`.
This mirrors `.load(from:)`'s shape rather than bolting paste handling
onto the file-loading path.

**Route all three entry points (button, Cmd+V, drop) through one pair of
methods on `CompareDocument`: `pasteLeft(_ text: String)` /
`pasteRight(_ text: String)`, plus `pasteActiveSide()` that reads
`NSPasteboard.general.string(forType: .string)` and calls whichever side
is active.** The drop handler and the paste button both already have the
text in hand (from the dropped item / from the pasteboard), so they call
`pasteLeft`/`pasteRight` directly; only the Cmd+V shortcut needs the
active-side pasteboard read. This keeps `pasteLeft`/`pasteRight` as the
single place that constructs a `.pasted` `FileInfo` and calls
`recompute()`, so button, keyboard, and drop can't drift out of sync.

**`reload()` and `applyLineEdit` special-case `.pasted` sources by
skipping their disk I/O, not by disabling the calling UI.** `reload()`
already loops "if there's a URL, reload it" per side — extending that to
"if `case .file(let url) = source`" makes a pasted side a no-op for free.
`applyLineEdit` gains the same switch: for `.pasted`, it updates
`FileInfo.text` in place (rebuilding the `FileInfo` via `.fromPasted`
would reset the paste timestamp, so it copies the existing `FileInfo`
with new text and the original `source`) and calls `recompute()` instead
of `try newText.write(to:...)`. The Reload/copy-row buttons stay enabled
and clickable either way — no new disabled-state UI is needed, since the
result is simply a no-op or an in-memory-only update.

**Drop handling gains a fallback from `URL` to plain text, in that
order.** `ContentView.handleDrop` currently registers only `[.fileURL]`;
it changes to `[.fileURL, .text]` and, per provider, tries
`loadObject(ofClass: URL.self)` first (existing file-drop path) and, if
that fails to produce a URL, falls back to
`loadObject(ofClass: NSString.self)` and calls `pasteLeft`/`pasteRight`
with the string. This preserves today's file-drop behavior exactly and
only adds the plain-text path as a fallback.

## Risks / Trade-offs

- [Risk] Changing `FileInfo.url` from a stored non-optional to a
  computed property is a breaking change to every existing call site
  that constructs or reads it. → Mitigation: the computed `url`
  read-compatibility shim above keeps read sites compiling unchanged;
  only the handful of sites that *construct* a `FileInfo` (`load(from:)`,
  the new `fromPasted`) or that need paste-aware branching (`reload`,
  `applyLineEdit`) need edits.
- [Risk] A pasted pane's timestamp resets if `applyLineEdit` accidentally
  rebuilds the `FileInfo` via `.fromPasted` instead of copying it. →
  Mitigation: called out explicitly in the decision above; covered by a
  test asserting the paste timestamp is stable across a row-copy edit.
