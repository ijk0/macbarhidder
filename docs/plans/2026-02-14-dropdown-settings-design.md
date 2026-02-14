# Dropdown Panel & Settings — Design

## Goal

Improve hidden icon access with a dropdown panel showing screenshots of hidden icons, and add a settings window for configuration.

## Dropdown Panel

- Left-click the `<` chevron → show a dropdown NSPanel below the menu bar at the chevron's position
- Content: screenshot of hidden menu bar region (everything left of `|`) via `CGWindowListCreateImage`
- Click-through: clicking an icon in the screenshot forwards the click to the real menu bar position via `CGEvent` posting
- Dismiss: click outside, Escape, or auto-dismiss after the auto-collapse timer
- Separator stays collapsed while dropdown is showing — dropdown replaces the expand behavior

## Settings Window

- Right-click the `<` chevron → opens a settings window
- Content:
  - Instructions: "Hold Cmd and drag menu bar icons to arrange them. Icons to the left of | will be hidden."
  - Auto-collapse delay slider (1–10 seconds, default 3)
  - Launch at login toggle
  - Quit MacBarHidder button
- Standard small NSWindow, non-modal, closes on deactivate
- Delay setting saved in UserDefaults via RuleStore

## Components

```
SeparatorStatusItem (modified)
  - Left-click: show DropdownPanelController instead of expanding separator
  - Right-click: open SettingsWindowController

DropdownPanelController (NEW)
  - Captures screenshot of hidden menu bar region
  - Shows NSPanel below chevron with screenshot
  - Click-through via CGEvent coordinate forwarding
  - Dismisses on outside click / Escape / timer

SettingsWindowController (NEW)
  - Small NSWindow with SwiftUI SettingsView
  - Auto-collapse delay slider
  - Launch at login toggle
  - Instructions + quit button

BarToggleController (modified)
  - autoCollapseDelay becomes settable (read from UserDefaults)
```

- No new permissions required
- No AX APIs
- RuleStore extended with autoCollapseDelay key
