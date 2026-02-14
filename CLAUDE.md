# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Build & Test Commands

This project uses **devenv** (Nix) for the development environment and **XcodeGen** to generate the Xcode project.

```bash
# Generate Xcode project (required after adding/removing files or changing project.yml)
xcodegen generate

# Build (must use system Xcode, not Nix-provided toolchain)
env -i HOME="$HOME" PATH="/usr/bin:/bin:/usr/sbin:/sbin:/Applications/Xcode.app/Contents/Developer/usr/bin" \
  DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
  xcodebuild -project MacBarHidder.xcodeproj -scheme MacBarHidder -configuration Debug -derivedDataPath .build build

# Run all tests
env -i HOME="$HOME" PATH="/usr/bin:/bin:/usr/sbin:/sbin:/Applications/Xcode.app/Contents/Developer/usr/bin" \
  DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
  xcodebuild -project MacBarHidder.xcodeproj -scheme MacBarHidderTests -configuration Debug -derivedDataPath .build test

# Install and launch
rm -rf /Applications/MacBarHidder.app
cp -R .build/Build/Products/Debug/MacBarHidder.app /Applications/MacBarHidder.app
open /Applications/MacBarHidder.app
```

The `env -i` wrapper is required because devenv's Nix environment overrides toolchain paths that xcodebuild needs from the system Xcode installation.

## Architecture

**Entry point:** `main.swift` → `NSApplication` with `.accessory` activation policy (no Dock icon). SwiftUI's `@main App` lifecycle does not work reliably for `LSUIElement` menu bar apps — `applicationDidFinishLaunching` never fires.

**Core flow:**
- `AppDelegate.applicationDidFinishLaunching` creates `SeparatorStatusItem`
- `SeparatorStatusItem` owns two `NSStatusItem`s: a toggle chevron (`<`/`>`) and a separator (`|`)
- Left-click chevron → `BarToggleController.toggle()` which flips `@Published isCollapsed`
- Right-click chevron → opens Settings window (auto-collapse delay, launch at login, quit)
- `SeparatorStatusItem` observes `isCollapsed` via Combine and sets separator width to 20px (expanded) or 10,000px (collapsed) to push icons off-screen
- Auto-collapse fires after configurable delay (default 3s); also collapses on `applicationDidResignActive`

**Settings:** `SettingsWindowController` hosts a SwiftUI `SettingsView` in an NSWindow. Configures auto-collapse delay (persisted in `RuleStore`), launch at login (via `SMAppService`), and quit.

**No Accessibility permissions required.** The app hides icons purely by expanding a wide separator NSStatusItem (10,000px) that pushes icons to its left off-screen. Users Cmd+drag their own icons into position around the separator.

**Persistence:** `RuleStore` wraps `UserDefaults` with `NSLock` for thread-safe hidden item set, ordering, and auto-collapse delay.

## Key Constraints

- **Swift 6 strict concurrency:** All UI/state classes are `@MainActor`. Tests must also be `@MainActor`. **Do not remove `.receive(on: DispatchQueue.main)` from Combine pipelines or simplify `DispatchWorkItem` timer patterns** — these are required for runtime correctness even if they appear redundant at compile time.
- **macOS 13.0+ deployment target** (project.yml says 13.0; user runs macOS 26)
- **Notched MacBooks:** Status items can be hidden behind the notch when the menu bar is crowded. Users must Cmd+drag items to position them.
- **LSUIElement:** Set in `project.yml` via `INFOPLIST_KEY_LSUIElement: YES`. The app has no Dock icon and no main menu.

## Testing Patterns

- Timer-based tests use injectable delays (`autoCollapseDelay: 0.1`) with `XCTestExpectation`
- Persistence tests create isolated `UserDefaults(suiteName:)` suites to avoid cross-test state
- `ProjectSanityTests` verifies required documentation files exist
