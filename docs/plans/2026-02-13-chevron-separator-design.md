# Chevron Separator — Hide/Show Toggle Design

## Summary

Add a Bartender-style chevron separator (`<`/`>`) to the menu bar that toggles visibility of hidden status items inline. Hidden items slide left past the separator when collapsed, and restore to visible positions when expanded. Auto-collapses after 3 seconds.

## How It Works

1. **NSStatusItem as separator** — A chevron icon (`<` collapsed, `>` expanded) anchored in the menu bar.
2. **Hiding** — Items marked hidden are repositioned to far-left (x ≈ 0) via AX `kAXPositionAttribute`.
3. **Showing** — Clicking the chevron restores hidden items to their saved positions.
4. **Auto-collapse** — After 3 seconds (or click-away), items hide again automatically.

## Architecture

### Components

- **SeparatorStatusItem** — Manages the NSStatusItem with chevron icon. Handles click events, delegates to BarToggleController.
- **BarToggleController** — Orchestrates expand/collapse transitions. Manages auto-collapse timer. Owns the collapsed/expanded state.
- **PositionCache** — Stores each item's original CGPoint position before hiding. Persisted to UserDefaults so positions survive relaunches.
- **SystemAXMenuBarClient** (existing, implement stubs) — `moveToHiddenBar`: sets item position to far-left. `moveToMainBar`: restores item to cached position.

### Flow

```
Click chevron
  → BarToggleController.toggle()
    → if collapsed → expand:
        for each hidden item:
          read cached position
          AXUIElementSetAttributeValue(item, kAXPositionAttribute, savedPosition)
        start 3s auto-collapse timer
        update chevron to ">"
    → if expanded → collapse:
        for each hidden item:
          cache current position (if not already cached)
          AXUIElementSetAttributeValue(item, kAXPositionAttribute, CGPoint(x: 0, y: 0))
        cancel timer
        update chevron to "<"
```

### Auto-Collapse

- 3-second `DispatchWorkItem` timer, cancelled on re-click or new toggle.
- Collapses on `NSApplication.didResignActiveNotification` (user clicks away).
- Timer duration stored in UserDefaults, default 3.0s.

### AX Implementation

`SystemAXMenuBarClient.moveToHiddenBar(itemID:)`:
1. Find the AXUIElement for the item by matching ID.
2. Cache its current position.
3. Set `kAXPositionAttribute` to `CGPoint(x: 0, y: menuBarY)`.
4. Return `.success` or `.failed` if attribute not settable.

`SystemAXMenuBarClient.moveToMainBar(itemID:)`:
1. Look up cached position for itemID.
2. Set `kAXPositionAttribute` to the cached position.
3. Return `.success` or `.failed`.

### Position Cache

- Dictionary `[String: CGPoint]` keyed by item ID.
- Persisted to UserDefaults as encoded data.
- Rebuilt on launch by scanning current positions of all known hidden items.

## V1 Limitations

- Some system items (Control Center, Spotlight, Clock) cannot be moved — skip silently, mark as unmovable.
- Position restore may drift after reboot — re-discover on launch.
- No drag-and-drop reordering in the menu bar itself (use existing window UI).
- Only works with items from `com.apple.systemuiserver`; third-party status items from other processes need separate AX element lookup (future work).

## Testing Strategy

- **BarToggleController**: Unit test with mock AX client. Verify expand/collapse state transitions, timer scheduling/cancellation.
- **PositionCache**: Unit test persistence roundtrip.
- **SeparatorStatusItem**: Manual test — click chevron, verify icon changes.
- **AX movement**: Manual test on real menu bar (AX operations can't be unit tested without a running menu bar).
