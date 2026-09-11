# Text Compare (macOS)

A native macOS dual-pane text/file compare tool, in the spirit of Beyond
Compare: open two files side by side, see line- and character-level
differences highlighted, and step through them.

## Features

- Side-by-side compare with synchronized scrolling
- Line-level diff (Myers algorithm) plus character-level highlighting
  within changed lines
- Added / removed / changed rows color-coded, with filler rows so both
  sides stay aligned
- `All` / `Diffs` / `Same` row filters, `Prev` / `Next` difference
  navigation, `Swap`, `Reload`
- Drag-and-drop to open files; per-file info strip (modified date, byte
  size, text encoding, line-ending style)

## Building

Requires Xcode and [XcodeGen](https://github.com/yonaskolb/XcodeGen)
(`brew install xcodegen`).

```sh
xcodegen generate     # (re)generate TextCompare.xcodeproj from project.yml
open TextCompare.xcodeproj
```

Or build and package a `.pkg` installer in one step:

```sh
./make.sh
```

See the comment header in `make.sh` for signing options (ad-hoc by default;
pass `APP_SIGN_IDENTITY`/`PKG_SIGN_IDENTITY` for Developer ID signing).

## Project layout

- `project.yml` — XcodeGen spec; the source of truth for the generated
  `TextCompare.xcodeproj`
- `Sources/TextCompare/Models/` — diff engine (generic Myers diff),
  row-alignment/highlight builder, and the app's observable document state
- `Sources/TextCompare/Views/` — the dual-pane SwiftUI UI
- `Sources/TextCompare/Assets.xcassets/` — app icon
- `make.sh` — Release build + `.pkg` installer packaging
