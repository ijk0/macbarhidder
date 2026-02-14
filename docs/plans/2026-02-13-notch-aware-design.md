# Notch-Aware Menu Bar Hiding — Design

## Goal

Icons visually slide into the MacBook notch when collapsed, and slide back out when expanded. A small pet character lives at the notch edge. Notch-only (no non-notch fallback).

## Approach

Layer a visual animation (NSPanel overlay) on top of the existing NSStatusItem width-based hiding. The panel is purely cosmetic — the 10,000px separator width hack remains the real hiding mechanism.

## Notch Detection & Window

- Detect notch: `NSScreen.main.safeAreaInsets.top > 0`
- Notch width: `screen.frame.width - leftPadding - rightPadding` from safe area insets
- NSPanel: borderless, transparent, non-activating, window level `.mainMenu + 3`
- Spans from notch left edge to separator chevron position
- SkyLight framework (dlopen) for cross-desktop visibility
- Always present but mostly invisible — renders during animations and for the pet

## Slide Animation

**Collapse (click `<`):**
1. Screenshot menu bar icons left of separator via `CGWindowListCreateImage`
2. Draw screenshot on NSPanel
3. Animate sliding rightward into notch (SwiftUI spring: response 0.42, damping 0.8)
4. Fade opacity to 0 as icons reach notch edge
5. Apply real 10,000px separator width after animation completes

**Expand (click `>`):**
1. Set separator width to 20px (icons reappear behind panel)
2. Animate screenshot sliding leftward out of notch
3. Fade panel out to reveal real icons

## Notch Pet

- Small SwiftUI shape (sleeping cat or blob) at right edge of notch
- Idle: gentle breathing/bobbing animation (subtle scale oscillation)
- React to collapse: ducks/moves aside as icons slide in, peeks back
- React to expand: watches icons leave
- Minimal — SwiftUI shapes with simple animations, no sprites
- Part of the same NSPanel

## Components

```
main.swift (unchanged)
  → AppDelegate
      → SeparatorStatusItem (unchanged — width hack + chevron)
      → NotchPanelController (NEW)
           → NotchDetector: detects notch, returns geometry
           → NotchPanel: NSPanel subclass, borderless, transparent
           → NotchContentView (SwiftUI):
               → SlideAnimationView: draws icon snapshot, animates slide
               → NotchPetView: the character with idle/react states
      → SkyLightLoader (NEW): dlopen wrapper for private framework
```

- SeparatorStatusItem gains a callback to notify NotchPanelController before/after collapse/expand
- BarToggleController unchanged
- No new permissions required
- Private APIs: SkyLight framework for window space management (not App Store compatible)
