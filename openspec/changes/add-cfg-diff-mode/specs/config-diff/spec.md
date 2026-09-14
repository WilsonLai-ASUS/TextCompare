## Purpose

Lets users compare two `key=value` config-style text files by key rather than by line position, so that keys reordered between the two files are not misreported as changes.

## ADDED Requirements

### Requirement: CFG Mode Toggle
The system SHALL provide a "CFG" button next to the "Find" button that toggles key-based comparison mode on and off for the currently loaded files.

#### Scenario: Enabling CFG mode
- **WHEN** the user clicks the "CFG" button while it is off
- **THEN** the system re-computes the displayed rows using key-based comparison instead of positional line comparison

#### Scenario: Disabling CFG mode
- **WHEN** the user clicks the "CFG" button while it is on
- **THEN** the system re-computes the displayed rows using the standard positional line diff

### Requirement: Key-Value Line Parsing
While CFG mode is active, the system SHALL parse each line of both files as a `key=value` pair by splitting on the first `=` character, trimming leading and trailing whitespace from the key, and keeping the value exactly as it appears after that first `=` (including any further `=` characters).

#### Scenario: Value containing additional "=" characters
- **WHEN** a line reads `redirect=http://a.com?x=1`
- **THEN** the parsed key is `redirect` and the parsed value is `http://a.com?x=1`

#### Scenario: Line with empty value
- **WHEN** a line reads `wl0.7_sched_v2=`
- **THEN** the parsed key is `wl0.7_sched_v2` and the parsed value is an empty string

#### Scenario: Line with no "=" or blank line
- **WHEN** a line contains no `=` character, or is blank
- **THEN** the system SHALL skip that line and SHALL NOT display it as a row in CFG mode

#### Scenario: Comparing a CRLF file against an LF file
- **WHEN** the left file uses CRLF line endings and the right file uses LF line endings (or vice versa), and a key's value is otherwise identical on both sides
- **THEN** the trailing carriage return SHALL NOT be treated as part of the value, so the key is classified as `same`, not `changed`

### Requirement: Key-Based Row Pairing and Classification
While CFG mode is active, the system SHALL pair parsed key-value entries from the left and right files by key, independent of the order in which the keys appear in each file, and SHALL classify each key as follows:

- Key present only on the left: classified as `removed`.
- Key present only on the right: classified as `added`.
- Key present on both sides with an exact, character-for-character different value: classified as `changed`.
- Key present on both sides with an identical value: classified as `same`.

#### Scenario: Key only on the left
- **WHEN** a key exists in the left file and not in the right file
- **THEN** the system displays that key as `removed` (present on the left side of the row, absent on the right)

#### Scenario: Key only on the right
- **WHEN** a key exists in the right file and not in the left file
- **THEN** the system displays that key as `added` (present on the right side of the row, absent on the left)

#### Scenario: Same key, different value
- **WHEN** a key exists on both sides with values that differ by even a single character (including differences in surrounding whitespace)
- **THEN** the system displays that key as `changed`, with the differing characters of the value highlighted

#### Scenario: Same key, identical value
- **WHEN** a key exists on both sides with byte-for-byte identical values
- **THEN** the system displays that key as `same`

### Requirement: Row Ordering in CFG Mode
While CFG mode is active, the system SHALL order the displayed rows alphabetically by key, regardless of each file's original line order.

#### Scenario: Reordered keys across files
- **WHEN** the left and right files contain the same keys in different orders
- **THEN** the rows are displayed in a single alphabetically-sorted sequence, not in either file's original order

### Requirement: Duplicate Key Handling
While CFG mode is active, if the same key appears more than once within a single file, the system SHALL use only the value from that key's last occurrence in that file for comparison purposes.

#### Scenario: Duplicate key within one file
- **WHEN** the left file contains the same key twice with two different values
- **THEN** the system uses the value from the second (last) occurrence when comparing against the right file

### Requirement: Existing Diff Tools Remain Available in CFG Mode
While CFG mode is active, the existing find, filter (All/Diffs/Same), and Prev/Next diff navigation controls SHALL continue to operate on the key-based rows exactly as they do on positional rows.

#### Scenario: Filtering to diffs only in CFG mode
- **WHEN** CFG mode is active and the user selects the "Diffs" filter
- **THEN** the system shows only rows classified as `changed`, `added`, or `removed`

#### Scenario: Searching in CFG mode
- **WHEN** CFG mode is active and the user searches for text
- **THEN** the system searches the key-value rows currently displayed, the same way it searches positional rows
