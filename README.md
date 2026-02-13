# MacBarHidder

MacBarHidder is a minimal macOS menu bar utility that hides selected status icons into a secondary bar and preserves hidden-bar order.

## Features (V1)

- Accessibility permission gate and onboarding screen.
- Inventory service boundary for menu bar items.
- Hide, unhide, and reorder workflows via `DragCoordinator`.
- Status item refresh action wiring.
- Hidden item and order persistence via `UserDefaults`.

## Tooling

- Swift 6
- SwiftUI + AppKit
- XCTest
- XcodeGen
- `devenv` for local dev shell and tool provisioning

## Development Setup

1. Enter dev shell and generate project:
   - `devenv shell -- xcodegen generate`
2. Run tests:
   - `xcodebuild -project MacBarHidder.xcodeproj -scheme MacBarHidder -destination 'platform=macOS' test`

## Manual Verification

Use the runbook in `docs/testing/manual-checklist.md`.

## Known Limitations

- Accessibility automation reliability varies by macOS release and status item implementation.
- Some menu bar icons are discoverable but not movable through AX APIs.
- Main menu bar ordering is not managed in V1.
- AX move operations currently use a minimal adapter; unsupported operations return failure and should not persist hidden-state corruption.
- V1 does not guarantee support for every first-party and third-party status item.
