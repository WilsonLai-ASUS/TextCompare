## Why

Users often want to compare a snippet of text they already have on the
clipboard, or just selected in another app, without saving it to a file
first. Today both compare panes only accept a real file (via the Open
panel or file drag-and-drop), so every comparison — even a quick,
throwaway one — requires an import step.

## What Changes

- Add a paste entry point next to each pane's path field (an icon button
  beside the existing folder button) that loads clipboard text into that
  side.
- Add Cmd+V, targeting the currently active pane, as a keyboard entry
  point — consistent with the existing Cmd+A/Cmd+C/Cmd+F active-pane
  model.
- Extend the existing drag-and-drop target to also accept plain text (not
  just file URLs): dropping a text selection onto a pane is treated the
  same as pasting.
- Pasting replaces whatever the target pane currently holds (a file or
  previously pasted text) immediately, with no confirmation prompt —
  consistent with how dropping a new file already replaces a pane's
  content today.
- A pane holding pasted text has no backing file: `Reload` has no effect
  for that pane, and the per-row "copy the other side into this row"
  action updates the pasted pane's in-memory text and re-diffs, without
  writing anything to disk.
- The per-pane info strip shows a "pasted at HH:mm:ss" timestamp instead
  of a modified date for pasted content; byte size and line-ending
  detection still work, computed from the in-memory text.
- Out of scope: no free-form editable text boxes (panes stay a load-then-
  diff model), and no way to save pasted content back out to a file.

## Capabilities

### New Capabilities
- `paste-text-input`: lets either compare pane be filled by pasting
  (button or Cmd+V) or drag-dropping plain text, as an alternative to
  opening a file, and defines how the rest of the app (reload, row copy,
  info strip) behaves for a pane with no backing file.

### Modified Capabilities
(none — the project has no existing specs yet)

## Impact

- `Sources/TextCompare/Utilities/FileInspector.swift` — `FileInfo` needs
  to represent "no backing file" (e.g. an optional `url`, or a source
  case) while still deriving byte size / line ending / encoding from the
  in-memory text.
- `Sources/TextCompare/Models/CompareDocument.swift` — new
  `pasteLeft`/`pasteRight`/`pasteActiveSide` methods; `reload()` and the
  row-copy `applyLineEdit()` path need to special-case panes with no
  backing file.
- `Sources/TextCompare/Views/PathBarView.swift` — new paste button next
  to the folder button; info strip date display for pasted content.
- `Sources/TextCompare/Views/ContentView.swift` — `onDrop` needs to also
  accept a plain-text type alongside `.fileURL`; a new hidden Cmd+V
  button wired the same way as the existing Cmd+A/Cmd+C buttons.
