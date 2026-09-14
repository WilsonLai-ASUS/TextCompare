# paste-text-input Specification

## Purpose

Lets either compare pane be filled by pasting or drag-dropping plain
text, so a comparison can start from clipboard content or a text
selection without first saving it to a file.

## Requirements

### Requirement: Paste text into a pane
The system SHALL let the user replace a pane's content with the current
system clipboard text, either by clicking a paste button next to that
pane's path field or by pressing Cmd+V while that pane is the active
pane.

#### Scenario: Pasting via the paste button
- **WHEN** the user clicks the paste button next to a pane's path field
  and the system clipboard contains text
- **THEN** that pane's content is replaced with the clipboard text and
  the diff is recomputed

#### Scenario: Pasting via Cmd+V on the active pane
- **WHEN** the user presses Cmd+V while a pane is the active pane and
  the system clipboard contains text
- **THEN** that pane's content is replaced with the clipboard text and
  the diff is recomputed

#### Scenario: Clipboard has no text
- **WHEN** the user triggers paste, by button or Cmd+V, and the system
  clipboard contains no text
- **THEN** the pane's content is left unchanged

### Requirement: Drag-and-drop plain text onto a pane
The system SHALL accept a plain-text drag (such as a text selection from
another app) dropped onto a pane, treating it the same as pasting that
text into the pane, in addition to the existing file-URL drop behavior.

#### Scenario: Dropping a text selection
- **WHEN** the user drags a plain-text selection, not a file, from
  another app and drops it onto a pane
- **THEN** that pane's content is replaced with the dropped text and the
  diff is recomputed

#### Scenario: Dropping a file is unaffected
- **WHEN** the user drops a file URL onto a pane
- **THEN** the existing file-open behavior applies unchanged

### Requirement: Pasted content replaces existing pane content immediately
The system SHALL replace a pane's current content — whether a loaded
file or previously pasted text — as soon as new text is pasted or
dropped into it, without a confirmation prompt.

#### Scenario: Overwriting a pane that already holds a file
- **WHEN** the user pastes or drops text onto a pane that currently shows
  a loaded file
- **THEN** the pane's content is replaced immediately with no
  confirmation prompt

### Requirement: A pane with pasted content has no backing file
The system SHALL treat a pane filled by paste or drag-drop as having no
backing file on disk: reloading that pane SHALL have no effect, and the
pane's info strip SHALL show when the paste occurred instead of a file
modified date, while still showing byte size and line-ending style
detected from the in-memory text.

#### Scenario: Reload on a pasted pane
- **WHEN** the user triggers Reload while a pane holds pasted text
- **THEN** that pane's content is left unchanged

#### Scenario: Info strip for pasted content
- **WHEN** a pane holds pasted text
- **THEN** the info strip shows the time the paste occurred instead of a
  file modified date, and still shows the byte size and line-ending
  style detected from the text

### Requirement: Visible feedback before both panes are filled
The system SHALL, whenever either pane has no content yet, render the
compare area as a permanent left/right split instead of a blank canvas:
each half is clickable to make it the active pane, and a half that
already has content (pasted or file-loaded) shows that content as plain
text rather than showing nothing.

#### Scenario: Empty compare area shows a click target for each side
- **WHEN** neither pane has content yet
- **THEN** the compare area shows a left half and a right half separated
  by a divider, each clickable to become the active pane

#### Scenario: A single filled side is visible before the other is filled
- **WHEN** one pane has content and the other does not
- **THEN** the compare area shows that pane's text directly, instead of
  staying blank until both sides are filled

### Requirement: Row-level copy into a pasted pane updates memory only
The system SHALL let the user apply the per-row "copy the other side
into this row" action to a pane holding pasted text, updating that
pane's in-memory text and recomputing the diff, without writing to disk.

#### Scenario: Copying the other side's row into a pasted pane
- **WHEN** the user uses the per-row "copy other side into this row"
  action and the target pane holds pasted text
- **THEN** the pasted pane's in-memory text is updated and the diff is
  recomputed, and nothing is written to disk
