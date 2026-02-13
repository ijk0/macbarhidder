# MacBarHidder Design

**Date:** 2026-02-13  
**Target OS:** macOS Tahoe (macOS 26, as requested)

## Goal
Build the simplest possible Bartender-like macOS utility that can:
1. Let users choose menu bar icons to hide.
2. Show hidden icons in a secondary bar.
3. Reorder icons inside the hidden bar via drag-and-drop.
4. Remove icons from the hidden list by dragging back to the main bar.

## Decisions Confirmed
1. Control mechanism: Accessibility/UI automation APIs.
2. Hidden items access: secondary bar near the menu bar.
3. Interaction: drag-and-drop between main bar and hidden bar.
4. Setup: required Accessibility permission gate.
5. Reordering scope: hidden bar only (not main bar ordering).

## Non-Goals (V1)
1. App Store compliance.
2. Guaranteed support for every status item.
3. Main menu bar icon ordering.
4. Per-app advanced rules (time-based/show-on-hover/keyboard reveal modes).

## High-Level Architecture
The app is a native macOS utility (`SwiftUI + AppKit`) running as a menu-bar app with no Dock presence.

### Components
1. `PermissionGate`
- Checks/request Accessibility permission.
- Exposes app state: `needsPermission`, `ready`, `permissionRevoked`.

2. `MenuBarInventoryService`
- Uses AX APIs (`AXUIElement`) to discover status items from `SystemUIServer`.
- Produces normalized models with fields: `id`, `title`, `owningApp`, `frame`, `isMovable`.

3. `HiddenBarController`
- Owns an always-on-top borderless window aligned under/near the menu bar.
- Renders hidden item placeholders/icons in persisted order.

4. `DragCoordinator`
- Manages drag sessions for:
  - main bar -> hidden bar (hide)
  - hidden bar -> main bar (unhide)
  - hidden bar reorder (local reorder)
- Calls AX automation where needed.

5. `RuleStore`
- Persists hidden set and order (`UserDefaults` in V1 for minimal complexity).
- Restores state at launch.

6. `StatusItemUI`
- App’s own menu bar icon with minimal controls: open settings, refresh inventory, temporarily show all.

## Data Model (V1)
```swift
struct ManagedMenuItem: Codable, Hashable {
    let id: String
    let title: String
    let owningAppBundleID: String?
    var isHidden: Bool
    var hiddenOrder: Int?
}
```

Identity strategy for `id` (best effort):
1. Primary: AX element identity path hash.
2. Fallback: `owningAppBundleID + title` hash.

## Data Flow
1. Launch app.
2. `PermissionGate` checks trust status.
3. If not trusted, show onboarding and block manipulation features.
4. If trusted, `MenuBarInventoryService` snapshots items.
5. `RuleStore` loads hidden rules; hidden bar renders accordingly.
6. User drag action triggers `DragCoordinator`.
7. AX operation succeeds/fails.
8. On success, persist rule update and refresh UI; on failure, rollback UI and show inline error.

## Interaction Behavior
1. Hide icon: drag from main bar into hidden bar.
2. Unhide icon: drag from hidden bar back to main bar area.
3. Reorder hidden icons: drag within hidden bar.
4. Remove from hide list: same as unhide (drag back to main bar), removing `isHidden` flag.

## Error Handling
1. Permission missing/revoked:
- Enter read-only mode.
- Show persistent CTA to Accessibility settings.

2. Item not movable:
- Cancel drag.
- Show non-blocking message: item cannot be moved via accessibility APIs.

3. Item identity changed after app restart:
- Mark item unresolved.
- Attempt relink in background.
- Show unresolved state in settings.

4. Overlay alignment issues:
- Recompute geometry on display/space changes.
- Auto-reposition hidden bar.

## Testing Strategy
### Unit Tests
1. `RuleStore` persistence (hide/unhide/reorder roundtrip).
2. Identity matching fallback behavior.
3. Permission state transitions.

### Integration Tests (AX mocked)
1. Inventory discovery and refresh.
2. Hide/unhide operation success path.
3. Drag failure rollback behavior.
4. Reorder persistence.

### Manual Validation
1. First-run permission onboarding.
2. Hide/unhide at least 3 third-party icons.
3. Reorder hidden icons and restart app.
4. Revoke permission while app is running.
5. Verify behavior on notch and non-notch displays.

## Risks
1. AX reliability varies across macOS updates and status item implementations.
2. Some icons may not be movable despite being discoverable.
3. Identity stability can be weak across app restarts/updates.

## Minimal V1 Success Criteria
1. User can grant permission and see discoverable icons.
2. At least one third-party icon can be moved to hidden bar and restored.
3. Hidden order persists across restart.
4. Failure cases do not corrupt persisted rules.
