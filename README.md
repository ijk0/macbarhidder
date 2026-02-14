# MacBarHidder

A minimal macOS menu bar utility that hides status bar icons — no Accessibility permissions required.

## How It Works

MacBarHidder places two items in your menu bar: a chevron (`<`/`>`) and a separator (`|`). Icons to the left of `|` are hidden by expanding the separator to push them off-screen.

**Setup:** Hold `⌘` and drag your menu bar icons to arrange them. Place icons you want hidden to the left of `|`.

## Features

- **Left-click** the chevron to expand/collapse hidden icons
- **Right-click** the chevron to open Settings
- **Auto-collapse** after a configurable delay (default 3 seconds)
- **Launch at login** via Settings
- **No Dock icon** — runs as a menu bar utility
- **No permissions needed** — works purely with NSStatusItem width

## Requirements

- macOS 13.0+

## Development

Requires [devenv](https://devenv.sh) (Nix) and Xcode.

```bash
# Generate Xcode project
xcodegen generate

# Build
env -i HOME="$HOME" PATH="/usr/bin:/bin:/usr/sbin:/sbin:/Applications/Xcode.app/Contents/Developer/usr/bin" \
  DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
  xcodebuild -project MacBarHidder.xcodeproj -scheme MacBarHidder -configuration Debug -derivedDataPath .build build

# Run tests
env -i HOME="$HOME" PATH="/usr/bin:/bin:/usr/sbin:/sbin:/Applications/Xcode.app/Contents/Developer/usr/bin" \
  DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
  xcodebuild -project MacBarHidder.xcodeproj -scheme MacBarHidderTests -configuration Debug -derivedDataPath .build test

# Install and launch
cp -R .build/Build/Products/Debug/MacBarHidder.app /Applications/
open /Applications/MacBarHidder.app
```

The `env -i` wrapper is needed because devenv's Nix environment overrides toolchain paths.

## License

MIT
