# Notch-Aware Sliding Animation — Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Icons visually slide into the MacBook notch when collapsed, with a pet character at the notch edge.

**Architecture:** NSPanel overlay at the notch area handles all visuals. The existing NSStatusItem width hack remains the actual hiding mechanism. SkyLight private framework for cross-desktop window management.

**Tech Stack:** Swift 6, AppKit (NSPanel), SwiftUI (animations + pet), SkyLight (dlopen), CGWindowListCreateImage

---

### Task 1: NotchDetector

**Files:**
- Create: `MacBarHidder/Core/Notch/NotchDetector.swift`
- Create: `MacBarHidderTests/NotchDetectorTests.swift`

**Step 1: Write the failing test**

```swift
// MacBarHidderTests/NotchDetectorTests.swift
import XCTest
@testable import MacBarHidder

@MainActor
final class NotchDetectorTests: XCTestCase {

    func test_geometry_returnsNilWhenNoNotch() {
        // A zero-inset screen has no notch
        let geo = NotchDetector.geometry(topInset: 0, screenWidth: 1920, leftPadding: 0, rightPadding: 0)
        XCTAssertNil(geo)
    }

    func test_geometry_returnsValuesWhenNotchPresent() {
        // Simulates a 14" MBP: top inset 38, left/right padding ~190
        let geo = NotchDetector.geometry(topInset: 38, screenWidth: 3024, leftPadding: 190, rightPadding: 190)
        XCTAssertNotNil(geo)
        XCTAssertEqual(geo!.height, 38)
        XCTAssertEqual(geo!.notchWidth, 3024 - 190 - 190 + 4) // 2648
        XCTAssertEqual(geo!.notchCenterX, 3024 / 2) // 1512
    }
}
```

**Step 2: Run test to verify it fails**

Run the test script (see CLAUDE.md for exact xcodebuild command with env wrapper).
Expected: FAIL — `NotchDetector` not defined.

**Step 3: Write minimal implementation**

```swift
// MacBarHidder/Core/Notch/NotchDetector.swift
import AppKit

struct NotchGeometry: Equatable {
    let height: CGFloat
    let notchWidth: CGFloat
    let notchCenterX: CGFloat
}

enum NotchDetector {
    /// Pure function for testing. Pass values from NSScreen.
    static func geometry(topInset: CGFloat, screenWidth: CGFloat, leftPadding: CGFloat, rightPadding: CGFloat) -> NotchGeometry? {
        guard topInset > 0 else { return nil }
        return NotchGeometry(
            height: topInset,
            notchWidth: screenWidth - leftPadding - rightPadding + 4,
            notchCenterX: screenWidth / 2
        )
    }

    /// Convenience: detect from the main screen.
    static func detect() -> NotchGeometry? {
        guard let screen = NSScreen.main else { return nil }
        let insets = screen.safeAreaInsets
        return geometry(
            topInset: insets.top,
            screenWidth: screen.frame.width,
            leftPadding: insets.left,
            rightPadding: insets.right
        )
    }
}
```

**Step 4: Run tests, verify pass**

Expected: PASS (both tests).

**Step 5: Regenerate project and commit**

```bash
xcodegen generate
git add MacBarHidder/Core/Notch/NotchDetector.swift MacBarHidderTests/NotchDetectorTests.swift
git commit -m "feat: add NotchDetector with geometry calculation"
```

---

### Task 2: NotchPanel (NSPanel subclass)

**Files:**
- Create: `MacBarHidder/App/Notch/NotchPanel.swift`

No unit test for this task — it's pure AppKit window setup that requires a running app to verify.

**Step 1: Write the NSPanel subclass**

```swift
// MacBarHidder/App/Notch/NotchPanel.swift
import AppKit

@MainActor
final class NotchPanel: NSPanel {
    init(contentRect: NSRect) {
        super.init(
            contentRect: contentRect,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        level = NSWindow.Level(rawValue: Int(CGShieldingWindowLevel()))
        collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        isFloatingPanel = true
        canBecomeKey = false
        canBecomeMain = false
        isMovable = false
        ignoresMouseEvents = true
    }
}
```

**Step 2: Verify build succeeds**

Run the build command from CLAUDE.md. Expected: BUILD SUCCEEDED.

**Step 3: Commit**

```bash
xcodegen generate
git add MacBarHidder/App/Notch/NotchPanel.swift
git commit -m "feat: add NotchPanel NSPanel subclass"
```

---

### Task 3: SkyLightLoader

**Files:**
- Create: `MacBarHidder/Core/Notch/SkyLightLoader.swift`

No unit test — requires runtime with the private framework present.

**Step 1: Write the dlopen wrapper**

```swift
// MacBarHidder/Core/Notch/SkyLightLoader.swift
import Foundation

enum SkyLightLoader {
    private static let frameworkPath = "/System/Library/PrivateFrameworks/SkyLight.framework/Versions/A/SkyLight"

    private static var handle: UnsafeMutableRawPointer? = {
        dlopen(frameworkPath, RTLD_NOW)
    }()

    /// Returns true if SkyLight framework was loaded successfully.
    static var isAvailable: Bool { handle != nil }

    /// Look up a C symbol from SkyLight. Returns nil if not found.
    static func symbol<T>(_ name: String) -> T? {
        guard let handle else { return nil }
        guard let sym = dlsym(handle, name) else { return nil }
        return unsafeBitCast(sym, to: T.self)
    }
}
```

**Step 2: Verify build succeeds**

Expected: BUILD SUCCEEDED.

**Step 3: Commit**

```bash
xcodegen generate
git add MacBarHidder/Core/Notch/SkyLightLoader.swift
git commit -m "feat: add SkyLightLoader dlopen wrapper"
```

---

### Task 4: NotchPetView (SwiftUI)

**Files:**
- Create: `MacBarHidder/App/Notch/NotchPetView.swift`

No unit test — visual component.

**Step 1: Write the pet view**

```swift
// MacBarHidder/App/Notch/NotchPetView.swift
import SwiftUI

enum PetMood {
    case idle
    case ducking   // icons sliding in
    case waving    // icons sliding out
}

struct NotchPetView: View {
    var mood: PetMood = .idle

    // Breathing animation
    @State private var breatheScale: CGFloat = 1.0

    var body: some View {
        ZStack {
            // Body (rounded blob)
            Ellipse()
                .fill(.white.opacity(0.85))
                .frame(width: 16, height: 12)
                .scaleEffect(y: bodySquash, anchor: .bottom)

            // Eyes
            HStack(spacing: 4) {
                Circle().fill(.black).frame(width: 3, height: 3)
                Circle().fill(.black).frame(width: 3, height: 3)
            }
            .offset(y: eyeOffset)
        }
        .scaleEffect(breatheScale)
        .offset(y: verticalOffset)
        .onAppear {
            withAnimation(.easeInOut(duration: 2).repeatForever(autoreverses: true)) {
                breatheScale = 1.05
            }
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: mood)
    }

    private var bodySquash: CGFloat {
        switch mood {
        case .idle: 1.0
        case .ducking: 0.6
        case .waving: 1.1
        }
    }

    private var eyeOffset: CGFloat {
        switch mood {
        case .idle: -1
        case .ducking: 1
        case .waving: -2
        }
    }

    private var verticalOffset: CGFloat {
        switch mood {
        case .idle: 0
        case .ducking: 4
        case .waving: -2
        }
    }
}
```

**Step 2: Verify build succeeds**

Expected: BUILD SUCCEEDED.

**Step 3: Commit**

```bash
xcodegen generate
git add MacBarHidder/App/Notch/NotchPetView.swift
git commit -m "feat: add NotchPetView with idle/ducking/waving moods"
```

---

### Task 5: NotchContentView (SwiftUI host for animation + pet)

**Files:**
- Create: `MacBarHidder/App/Notch/NotchContentView.swift`

**Step 1: Write the content view**

```swift
// MacBarHidder/App/Notch/NotchContentView.swift
import SwiftUI

struct NotchContentView: View {
    let notchGeometry: NotchGeometry
    @ObservedObject var toggleController: BarToggleController

    @State private var iconImage: NSImage?
    @State private var slideOffset: CGFloat = 0
    @State private var slideOpacity: CGFloat = 1
    @State private var petMood: PetMood = .idle
    @State private var isAnimating = false

    private let openAnimation = Animation.spring(response: 0.42, dampingFraction: 0.8)
    private let closeAnimation = Animation.spring(response: 0.45, dampingFraction: 1.0)

    var body: some View {
        ZStack(alignment: .trailing) {
            // Sliding icon snapshot
            if let iconImage, isAnimating {
                Image(nsImage: iconImage)
                    .offset(x: slideOffset)
                    .opacity(slideOpacity)
            }

            // Pet at notch right edge
            NotchPetView(mood: petMood)
                .offset(x: -8, y: 4)
        }
        .frame(
            width: notchGeometry.notchWidth,
            height: notchGeometry.height
        )
        .onChange(of: toggleController.isCollapsed) { collapsed in
            if collapsed {
                animateCollapse()
            } else {
                animateExpand()
            }
        }
    }

    private func animateCollapse() {
        isAnimating = true
        slideOffset = 0
        slideOpacity = 1
        petMood = .ducking

        withAnimation(closeAnimation) {
            slideOffset = notchGeometry.notchWidth / 2
            slideOpacity = 0
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            isAnimating = false
            petMood = .idle
        }
    }

    private func animateExpand() {
        isAnimating = true
        slideOffset = notchGeometry.notchWidth / 2
        slideOpacity = 0
        petMood = .waving

        withAnimation(openAnimation) {
            slideOffset = 0
            slideOpacity = 1
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            isAnimating = false
            petMood = .idle
        }
    }

    /// Called externally to provide the icon screenshot before animating.
    func setIconSnapshot(_ image: NSImage) {
        iconImage = image
    }
}
```

**Step 2: Verify build succeeds**

Expected: BUILD SUCCEEDED.

**Step 3: Commit**

```bash
xcodegen generate
git add MacBarHidder/App/Notch/NotchContentView.swift
git commit -m "feat: add NotchContentView with slide animation and pet"
```

---

### Task 6: NotchPanelController (orchestrator)

**Files:**
- Create: `MacBarHidder/App/Notch/NotchPanelController.swift`

**Step 1: Write the controller**

```swift
// MacBarHidder/App/Notch/NotchPanelController.swift
import AppKit
import SwiftUI

@MainActor
final class NotchPanelController {
    private var panel: NotchPanel?
    private let toggleController: BarToggleController
    private let notchGeometry: NotchGeometry

    init?(toggleController: BarToggleController) {
        guard let geo = NotchDetector.detect() else { return nil }
        self.toggleController = toggleController
        self.notchGeometry = geo
        setupPanel()
    }

    private func setupPanel() {
        guard let screen = NSScreen.main else { return }
        let screenFrame = screen.frame

        let panelWidth = notchGeometry.notchWidth
        let panelHeight = notchGeometry.height
        let panelX = screenFrame.origin.x + (screenFrame.width - panelWidth) / 2
        let panelY = screenFrame.origin.y + screenFrame.height - panelHeight

        let frame = NSRect(x: panelX, y: panelY, width: panelWidth, height: panelHeight)
        let panel = NotchPanel(contentRect: frame)

        let contentView = NotchContentView(
            notchGeometry: notchGeometry,
            toggleController: toggleController
        )
        panel.contentView = NSHostingView(rootView: contentView)
        panel.orderFrontRegardless()

        self.panel = panel
    }

    /// Capture a screenshot of the menu bar region left of the separator.
    func captureMenuBarIcons() -> NSImage? {
        guard let screen = NSScreen.main else { return nil }
        let screenFrame = screen.frame
        // Capture the left portion of the menu bar (up to notch center)
        let captureRect = CGRect(
            x: screenFrame.origin.x,
            y: 0, // CGWindowListCreateImage uses top-left origin
            width: notchGeometry.notchCenterX - notchGeometry.notchWidth / 4,
            height: notchGeometry.height
        )
        guard let cgImage = CGWindowListCreateImage(
            captureRect,
            .optionOnScreenOnly,
            kCGNullWindowID,
            [.bestResolution]
        ) else { return nil }
        return NSImage(cgImage: cgImage, size: NSSize(width: captureRect.width, height: captureRect.height))
    }
}
```

**Step 2: Verify build succeeds**

Expected: BUILD SUCCEEDED.

**Step 3: Commit**

```bash
xcodegen generate
git add MacBarHidder/App/Notch/NotchPanelController.swift
git commit -m "feat: add NotchPanelController orchestrating panel and capture"
```

---

### Task 7: Wire into AppDelegate

**Files:**
- Modify: `MacBarHidder/App/MacBarHidderApp.swift`

**Step 1: Add NotchPanelController to AppDelegate**

Update `MacBarHidder/App/MacBarHidderApp.swift`:

```swift
import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let toggleController = BarToggleController()
    private var separatorItem: SeparatorStatusItem?
    private var notchPanelController: NotchPanelController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        separatorItem = SeparatorStatusItem(toggleController: toggleController)
        notchPanelController = NotchPanelController(toggleController: toggleController)
    }

    func applicationDidResignActive(_ notification: Notification) {
        toggleController.handleAppDidResignActive()
    }
}
```

**Step 2: Verify build succeeds**

Expected: BUILD SUCCEEDED.

**Step 3: Run all tests**

Expected: All 8 existing tests PASS.

**Step 4: Build, install, launch**

```bash
rm -rf /Applications/MacBarHidder.app
cp -R .build/Build/Products/Debug/MacBarHidder.app /Applications/MacBarHidder.app
open /Applications/MacBarHidder.app
```

Verify:
- Chevron `<` still appears in menu bar
- Pet blob is visible near the notch (small white blob, breathing gently)
- Clicking `<` → `>` shows slide animation attempt
- App still hides/shows icons via width hack

**Step 5: Commit**

```bash
git add MacBarHidder/App/MacBarHidderApp.swift
git commit -m "feat: wire NotchPanelController into AppDelegate"
```

---

### Task 8: Polish and tune animation

**Files:**
- Modify: `MacBarHidder/App/Notch/NotchContentView.swift`
- Modify: `MacBarHidder/App/Notch/NotchPanelController.swift`

This is an iterative task. After the basic wiring works:

**Step 1: Test the animation end-to-end**

Launch the app and toggle collapse/expand. Note what looks wrong:
- Does the icon snapshot capture the right region?
- Does the slide direction feel correct?
- Does the pet react at the right time?

**Step 2: Adjust timing and offsets**

Tune the spring parameters, slide offset distances, and pet mood transition delays based on visual testing. Adjust `captureMenuBarIcons()` capture rect if needed.

**Step 3: Ensure panel ignores mouse events during idle**

The panel should have `ignoresMouseEvents = true` (already set in NotchPanel) so it doesn't interfere with clicking real menu bar items. During animation it stays non-interactive.

**Step 4: Run all tests**

Expected: All tests PASS (none of the new visual code has tests, but existing tests must not break).

**Step 5: Commit**

```bash
git add -A
git commit -m "polish: tune notch slide animation and pet timing"
```

---

## Summary

| Task | Component | Type |
|------|-----------|------|
| 1 | NotchDetector | Logic + tests |
| 2 | NotchPanel | AppKit window |
| 3 | SkyLightLoader | Private API wrapper |
| 4 | NotchPetView | SwiftUI visual |
| 5 | NotchContentView | SwiftUI animation |
| 6 | NotchPanelController | Orchestrator |
| 7 | Wire into AppDelegate | Integration |
| 8 | Polish animation | Tuning |
