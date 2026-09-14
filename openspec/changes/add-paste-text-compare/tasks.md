## 1. Model: represent panes with no backing file

- [x] 1.1 Add a `ContentSource` enum (`.file(URL)` / `.pasted(Date)`) to
      `FileInfo`, replacing the stored `url: URL` with `source:
      ContentSource` and a computed `url: URL?` shim; verify the project
      still builds with no other file needing changes yet (compiler
      errors at this point should only be inside `FileInspector.swift`).
- [x] 1.2 Add `FileInfo.fromPasted(_ text: String) -> FileInfo`,
      computing `byteSize` from the UTF-8 byte count, line ending from
      the string's bytes (no BOM sniffing), `encodingName` fixed to
      `"Unicode (UTF-8)"`, and `source = .pasted(Date())`; verify a unit
      test asserts byte size, and both LF- and CRLF-terminated sample
      strings are detected correctly.

## 2. CompareDocument: paste entry points and no-file-aware paths

- [x] 2.1 Add `pasteLeft(_ text: String)` / `pasteRight(_ text: String)`
      that build a `FileInfo` via `.fromPasted` and call `recompute()`;
      verify a unit test pastes text into an empty document's left side
      and asserts `leftFile` is set and diff rows are computed.
- [x] 2.2 Add `pasteActiveSide()` that reads
      `NSPasteboard.general.string(forType: .string)` and calls
      `pasteLeft`/`pasteRight` based on `activeSide`, doing nothing when
      the pasteboard has no string; verify a unit test covers the
      no-string-on-pasteboard case leaving both sides unchanged.
- [x] 2.3 Update `reload()` to skip any side whose `source` is
      `.pasted`; verify a unit test where one side is file-backed and one
      is pasted — after editing the file on disk and calling `reload()`,
      the file-backed side picks up the change and the pasted side's
      text is unchanged.
- [x] 2.4 Update `applyLineEdit` so a `.pasted` target side copies the
      existing `FileInfo` with the edited text (keeping its original
      `source`/timestamp) and calls `recompute()`, instead of writing to
      disk; verify a unit test performs a row copy into a pasted side and
      asserts the text changed, no file was written, and the paste
      timestamp is unchanged.

## 3. UI: PathBarView paste button and info strip

- [x] 3.1 Add a paste icon button next to each side's existing folder
      button, calling `document.pasteLeft`/`pasteRight` with the current
      pasteboard string; verify by running the app and confirming the
      button fills a pane from clipboard text.
- [x] 3.2 Update the path field and info strip to show a pasted-content
      placeholder (e.g. "(Pasted text)") and a "Pasted at HH:mm:ss"
      timestamp in place of a file path/modified date when `source` is
      `.pasted`, while still showing byte size and line-ending style;
      verify visually in the running app.

## 4. UI: ContentView keyboard and drag-drop entry points

- [x] 4.1 Add a hidden Cmd+V button wired the same way as the existing
      Cmd+A/Cmd+C buttons (inactive while the search field is focused),
      calling `document.pasteActiveSide()`; verify by clicking a pane to
      make it active, copying text elsewhere, and pressing Cmd+V.
- [x] 4.2 Extend `onDrop` to register `.text` alongside `.fileURL`,
      trying `loadObject(ofClass: URL.self)` first and falling back to
      `loadObject(ofClass: NSString.self)` to call
      `pasteLeft`/`pasteRight` when the drop isn't a file URL; verify by
      dragging a text selection from another app onto each pane, and by
      confirming existing file drag-and-drop still works unchanged.

## 5. Tests and manual verification

- [x] 5.1 Add unit tests in `Tests/TextCompareTests/` covering
      `FileInfo.fromPasted`, `pasteLeft`/`pasteRight`, `reload()`
      leaving a pasted side untouched, and `applyLineEdit`'s in-memory-
      only update on a pasted side; verify the `TextCompareTests` target
      passes (`xcodebuild test`).
- [ ] 5.2 Manually walk through all three entry points (paste button,
      Cmd+V, drag-drop of a text selection) against the scenarios in
      `specs/paste-text-input/spec.md`, including swap/filter/search
      with one pasted and one file-backed side; verify behavior matches
      and nothing crashes.

## 6. Follow-up found during manual testing: no feedback before both sides are filled

- [x] 6.1 The compare area was a blank canvas whenever either side was
      empty, so there was no way to tell which pane Cmd+V would target,
      and a lone paste/file-load showed no visible content at all. Add a
      permanent left/right split in `CompareView.swift`, shown whenever
      `leftFile`/`rightFile` is nil, where each half is click-to-activate
      and a filled half shows its raw text directly; verify by rebuilding
      (`xcodebuild build`) and running the test suite
      (`xcodebuild test`).
