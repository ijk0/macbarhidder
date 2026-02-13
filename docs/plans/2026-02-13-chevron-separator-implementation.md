# Chevron Separator Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Add a Bartender-style chevron separator NSStatusItem that toggles hidden menu bar items inline, with 3-second auto-collapse.

**Architecture:** A `SeparatorStatusItem` owns the NSStatusItem chevron. A `BarToggleController` manages collapsed/expanded state, delegates AX movement to `SystemAXMenuBarClient`, and runs an auto-collapse timer. A `PositionCache` persists original item positions so they can be restored.

**Tech Stack:** Swift 6, AppKit (NSStatusItem), Accessibility APIs (AXUIElement), XCTest

**Build command:** `env -i HOME="$HOME" PATH="/usr/bin:/bin:/usr/sbin:/sbin:/Applications/Xcode.app/Contents/Developer/usr/bin" DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild -project MacBarHidder.xcodeproj -scheme MacBarHidderTests -configuration Debug -derivedDataPath .build test 2>&1`

**Regenerate project before building:** `xcodegen generate`

**Important:** All new classes that call AX APIs or interact with `@MainActor` types must themselves be `@MainActor`. Swift 6 strict concurrency is enabled. All protocols consumed by `@MainActor` classes must also be `@MainActor`.

---

### Task 1: PositionCache — persist item positions

**Files:**
- Create: `MacBarHidder/Core/Cache/PositionCache.swift`
- Test: `MacBarHidderTests/PositionCacheTests.swift`

**Step 1: Write the failing test**

```swift
// MacBarHidderTests/PositionCacheTests.swift
import XCTest
import CoreGraphics
@testable import MacBarHidder

final class PositionCacheTests: XCTestCase {
    func test_saveAndLoad_roundtripsPosition() {
        let defaults = UserDefaults(suiteName: "PositionCacheTests")!
        defaults.removePersistentDomain(forName: "PositionCacheTests")
        let cache = PositionCache(defaults: defaults)

        cache.save(itemID: "wifi-123", position: CGPoint(x: 800, y: 0))

        XCTAssertEqual(cache.position(for: "wifi-123"), CGPoint(x: 800, y: 0))
    }

    func test_position_returnsNil_forUnknownItem() {
        let defaults = UserDefaults(suiteName: "PositionCacheTests2")!
        defaults.removePersistentDomain(forName: "PositionCacheTests2")
        let cache = PositionCache(defaults: defaults)

        XCTAssertNil(cache.position(for: "unknown"))
    }

    func test_removeAll_clearsCache() {
        let defaults = UserDefaults(suiteName: "PositionCacheTests3")!
        defaults.removePersistentDomain(forName: "PositionCacheTests3")
        let cache = PositionCache(defaults: defaults)
        cache.save(itemID: "a", position: CGPoint(x: 100, y: 0))

        cache.removeAll()

        XCTAssertNil(cache.position(for: "a"))
    }
}
```

**Step 2: Run test to verify it fails**

Run: `xcodegen generate && env -i HOME="$HOME" PATH="/usr/bin:/bin:/usr/sbin:/sbin:/Applications/Xcode.app/Contents/Developer/usr/bin" DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild -project MacBarHidder.xcodeproj -scheme MacBarHidderTests -configuration Debug -derivedDataPath .build test 2>&1 | tail -10`
Expected: FAIL — `PositionCache` not defined

**Step 3: Write minimal implementation**

```swift
// MacBarHidder/Core/Cache/PositionCache.swift
import CoreGraphics
import Foundation

final class PositionCache {
    private let defaults: UserDefaults
    private let key = "PositionCache.positions"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func save(itemID: String, position: CGPoint) {
        var dict = loadDict()
        dict[itemID] = [Double(position.x), Double(position.y)]
        defaults.set(dict, forKey: key)
    }

    func position(for itemID: String) -> CGPoint? {
        guard let pair = loadDict()[itemID], pair.count == 2 else { return nil }
        return CGPoint(x: pair[0], y: pair[1])
    }

    func removeAll() {
        defaults.removeObject(forKey: key)
    }

    private func loadDict() -> [String: [Double]] {
        defaults.dictionary(forKey: key) as? [String: [Double]] ?? [:]
    }
}
```

**Step 4: Run test to verify it passes**

Run: same as step 2
Expected: PASS

**Step 5: Commit**

```bash
git add MacBarHidder/Core/Cache/PositionCache.swift MacBarHidderTests/PositionCacheTests.swift
git commit -m "feat: add PositionCache for persisting menu bar item positions"
```

---

### Task 2: Implement AX move operations in SystemAXMenuBarClient

**Files:**
- Modify: `MacBarHidder/Core/Inventory/SystemAXMenuBarClient.swift` (lines 50-62, implement stubs)
- Modify: `MacBarHidder/Core/Inventory/AXMenuBarClient.swift` (add position to InventoryItem)

This task cannot be unit tested because AX operations require a running menu bar. We implement and verify manually.

**Step 1: Add position field to InventoryItem**

Modify `MacBarHidder/Core/Inventory/AXMenuBarClient.swift`:

```swift
struct InventoryItem: Hashable {
    let id: String
    let title: String
    let owningAppBundleID: String?
    let isMovable: Bool
    let position: CGPoint?
}
```

**Step 2: Fix all call sites that create InventoryItem**

Update `SystemAXMenuBarClient.listItems()` to read and pass position:

In the `children.enumerated().map` closure, before the `return InventoryItem(...)`:
```swift
let position = copyPoint(from: item, attribute: kAXPositionAttribute as CFString)
```

And update the return:
```swift
return InventoryItem(
    id: id,
    title: title,
    owningAppBundleID: nil,
    isMovable: isMovable(item),
    position: position
)
```

Add helper method to SystemAXMenuBarClient:
```swift
private func copyPoint(from element: AXUIElement, attribute: CFString) -> CGPoint? {
    var value: CFTypeRef?
    let error = AXUIElementCopyAttributeValue(element, attribute, &value)
    guard error == .success, let value else { return nil }
    var point = CGPoint.zero
    guard AXValueGetValue(value as! AXValue, .cgPoint, &point) else { return nil }
    return point
}
```

**Step 3: Implement moveToHiddenBar and moveToMainBar**

Replace the stubbed methods in `SystemAXMenuBarClient`:

```swift
private var positionCache = PositionCache()

func moveToHiddenBar(itemID: String) -> DragResult {
    guard checkIsTrusted() else { return .permissionDenied }
    guard let element = findElement(byID: itemID) else {
        return .failed("Item not found")
    }
    // Cache current position before moving
    if let pos = copyPoint(from: element, attribute: kAXPositionAttribute as CFString) {
        positionCache.save(itemID: itemID, position: pos)
    }
    return setPosition(of: element, to: CGPoint(x: -200, y: 0))
}

func moveToMainBar(itemID: String) -> DragResult {
    guard checkIsTrusted() else { return .permissionDenied }
    guard let element = findElement(byID: itemID) else {
        return .failed("Item not found")
    }
    guard let savedPos = positionCache.position(for: itemID) else {
        return .failed("No saved position for item")
    }
    return setPosition(of: element, to: savedPos)
}
```

Add helper methods:
```swift
private func findElement(byID itemID: String) -> AXUIElement? {
    guard let systemUIServer = NSRunningApplication.runningApplications(
        withBundleIdentifier: "com.apple.systemuiserver"
    ).first else { return nil }

    let appElement = AXUIElementCreateApplication(systemUIServer.processIdentifier)
    guard let menuBar = copyElement(from: appElement, attribute: kAXMenuBarAttribute as CFString) else {
        return nil
    }

    let children = copyElements(from: menuBar, attribute: kAXChildrenAttribute as CFString)
    let pid = "\(systemUIServer.processIdentifier)"
    return children.enumerated().first { index, item in
        let identifier = copyString(from: item, attribute: kAXIdentifierAttribute as CFString)
            ?? copyString(from: item, attribute: kAXHelpAttribute as CFString)
            ?? (copyString(from: item, attribute: kAXTitleAttribute as CFString)
                ?? copyString(from: item, attribute: kAXDescriptionAttribute as CFString)
                ?? "Item \(index + 1)")
        return "\(identifier)-\(pid)" == itemID
    }?.1
}

private func setPosition(of element: AXUIElement, to point: CGPoint) -> DragResult {
    var mutablePoint = point
    guard let axValue = AXValueCreate(.cgPoint, &mutablePoint) else {
        return .failed("Failed to create AXValue")
    }
    let error = AXUIElementSetAttributeValue(element, kAXPositionAttribute as CFString, axValue)
    guard error == .success else {
        return .failed("AX position set failed: \(error.rawValue)")
    }
    return .success
}
```

**Step 4: Update all test mocks that create InventoryItem**

In every test file, add `position: nil` to `InventoryItem(...)` calls. Files to update:
- `MacBarHidderTests/DragCoordinatorTests.swift` — the `.movable()` extension
- `MacBarHidderTests/DragFailureRollbackTests.swift` — the `.movable()` extension
- `MacBarHidderTests/HiddenBarViewModelTests.swift` — the `.item()` extension
- `MacBarHidderTests/HiddenBarOrderingTests.swift` — the InventoryItem constructors
- `MacBarHidderTests/MenuBarInventoryServiceTests.swift` — check for InventoryItem creation

Update extension pattern:
```swift
private extension InventoryItem {
    static func movable(_ id: String) -> InventoryItem {
        InventoryItem(id: id, title: id, owningAppBundleID: nil, isMovable: true, position: nil)
    }
}
```

**Step 5: Run all tests**

Run: `xcodegen generate && env -i HOME="$HOME" PATH="/usr/bin:/bin:/usr/sbin:/sbin:/Applications/Xcode.app/Contents/Developer/usr/bin" DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild -project MacBarHidder.xcodeproj -scheme MacBarHidderTests -configuration Debug -derivedDataPath .build test 2>&1 | tail -10`
Expected: ALL PASS

**Step 6: Commit**

```bash
git add MacBarHidder/Core/Inventory/AXMenuBarClient.swift MacBarHidder/Core/Inventory/SystemAXMenuBarClient.swift MacBarHidderTests/
git commit -m "feat: implement AX move operations with position caching"
```

---

### Task 3: BarToggleController — expand/collapse state machine

**Files:**
- Create: `MacBarHidder/App/Toggle/BarToggleController.swift`
- Test: `MacBarHidderTests/BarToggleControllerTests.swift`

**Step 1: Write the failing tests**

```swift
// MacBarHidderTests/BarToggleControllerTests.swift
import XCTest
@testable import MacBarHidder

@MainActor
final class BarToggleControllerTests: XCTestCase {
    func test_initialState_isCollapsed() {
        let sut = BarToggleController(
            dragCoordinator: makeDragCoordinator(),
            ruleStore: InMemoryRuleStore()
        )
        XCTAssertTrue(sut.isCollapsed)
    }

    func test_toggle_fromCollapsed_expandsAndMovesItemsToMainBar() {
        let ax = RecordingAXClient(items: [.movable("a")])
        let store = InMemoryRuleStore(hiddenIDs: ["a"])
        let coordinator = DragCoordinator(axClient: ax, ruleStore: store)
        let sut = BarToggleController(
            dragCoordinator: coordinator,
            ruleStore: store,
            autoCollapseDelay: 0 // disable for test
        )

        sut.toggle()

        XCTAssertFalse(sut.isCollapsed)
        XCTAssertTrue(ax.moveToMainBarCalled)
    }

    func test_toggle_fromExpanded_collapsesAndMovesItemsToHiddenBar() {
        let ax = RecordingAXClient(items: [.movable("a")])
        let store = InMemoryRuleStore(hiddenIDs: ["a"])
        let coordinator = DragCoordinator(axClient: ax, ruleStore: store)
        let sut = BarToggleController(
            dragCoordinator: coordinator,
            ruleStore: store,
            autoCollapseDelay: 0
        )

        sut.toggle() // expand
        ax.reset()
        sut.toggle() // collapse

        XCTAssertTrue(sut.isCollapsed)
        XCTAssertTrue(ax.moveToHiddenBarCalled)
    }

    func test_autoCollapse_collapsesAfterDelay() {
        let ax = RecordingAXClient(items: [.movable("a")])
        let store = InMemoryRuleStore(hiddenIDs: ["a"])
        let coordinator = DragCoordinator(axClient: ax, ruleStore: store)
        let sut = BarToggleController(
            dragCoordinator: coordinator,
            ruleStore: store,
            autoCollapseDelay: 0.1
        )

        sut.toggle() // expand
        XCTAssertFalse(sut.isCollapsed)

        let expectation = expectation(description: "auto-collapse")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            expectation.fulfill()
        }
        wait(for: [expectation], timeout: 1)

        XCTAssertTrue(sut.isCollapsed)
    }

    // MARK: - Helpers

    private func makeDragCoordinator() -> DragCoordinator {
        let ax = RecordingAXClient(items: [])
        let store = InMemoryRuleStore()
        return DragCoordinator(axClient: ax, ruleStore: store)
    }
}

private final class RecordingAXClient: DragAXClient {
    let items: [InventoryItem]
    private(set) var moveToHiddenBarCalled = false
    private(set) var moveToMainBarCalled = false

    init(items: [InventoryItem]) {
        self.items = items
    }

    func listItems() -> [InventoryItem] { items }

    func moveToHiddenBar(itemID: String) -> DragResult {
        moveToHiddenBarCalled = true
        return .success
    }

    func moveToMainBar(itemID: String) -> DragResult {
        moveToMainBarCalled = true
        return .success
    }

    func reset() {
        moveToHiddenBarCalled = false
        moveToMainBarCalled = false
    }
}

private final class InMemoryRuleStore: HiddenRuleStore {
    private var hiddenIDs: Set<String>
    private var order: [String] = []

    init(hiddenIDs: Set<String> = []) {
        self.hiddenIDs = hiddenIDs
    }

    func setHidden(id: String, hidden: Bool) {
        if hidden { hiddenIDs.insert(id) } else { hiddenIDs.remove(id) }
    }
    func isHidden(_ id: String) -> Bool { hiddenIDs.contains(id) }
    func setOrder(_ ids: [String]) { order = ids }
    func hiddenOrder() -> [String] { order }
}

private extension InventoryItem {
    static func movable(_ id: String) -> InventoryItem {
        InventoryItem(id: id, title: id, owningAppBundleID: nil, isMovable: true, position: nil)
    }
}
```

**Step 2: Run test to verify it fails**

Expected: FAIL — `BarToggleController` not defined

**Step 3: Write minimal implementation**

```swift
// MacBarHidder/App/Toggle/BarToggleController.swift
import Foundation

@MainActor
final class BarToggleController: ObservableObject {
    @Published private(set) var isCollapsed = true

    private let dragCoordinator: DragCoordinator
    private let ruleStore: HiddenRuleStore
    private let autoCollapseDelay: TimeInterval
    private var collapseTimer: DispatchWorkItem?

    init(
        dragCoordinator: DragCoordinator,
        ruleStore: HiddenRuleStore,
        autoCollapseDelay: TimeInterval = 3.0
    ) {
        self.dragCoordinator = dragCoordinator
        self.ruleStore = ruleStore
        self.autoCollapseDelay = autoCollapseDelay
    }

    func toggle() {
        if isCollapsed {
            expand()
        } else {
            collapse()
        }
    }

    func collapse() {
        cancelTimer()
        let hiddenIDs = ruleStore.hiddenOrder()
        for id in hiddenIDs {
            _ = dragCoordinator.hide(itemID: id)
        }
        isCollapsed = true
    }

    private func expand() {
        let hiddenIDs = ruleStore.hiddenOrder()
        for id in hiddenIDs {
            _ = dragCoordinator.unhide(itemID: id)
        }
        isCollapsed = false
        scheduleAutoCollapse()
    }

    private func scheduleAutoCollapse() {
        cancelTimer()
        guard autoCollapseDelay > 0 else { return }
        let item = DispatchWorkItem { [weak self] in
            self?.collapse()
        }
        collapseTimer = item
        DispatchQueue.main.asyncAfter(deadline: .now() + autoCollapseDelay, execute: item)
    }

    private func cancelTimer() {
        collapseTimer?.cancel()
        collapseTimer = nil
    }
}
```

**Step 4: Run tests to verify they pass**

Expected: ALL PASS

**Step 5: Commit**

```bash
git add MacBarHidder/App/Toggle/BarToggleController.swift MacBarHidderTests/BarToggleControllerTests.swift
git commit -m "feat: add BarToggleController with expand/collapse and auto-collapse timer"
```

---

### Task 4: SeparatorStatusItem — chevron NSStatusItem

**Files:**
- Create: `MacBarHidder/App/StatusItem/SeparatorStatusItem.swift`
- Modify: `MacBarHidder/App/MacBarHidderApp.swift`

This is UI code — manual test only (NSStatusItem can't be unit tested).

**Step 1: Create SeparatorStatusItem**

```swift
// MacBarHidder/App/StatusItem/SeparatorStatusItem.swift
import AppKit

@MainActor
final class SeparatorStatusItem {
    private let statusItem: NSStatusItem
    private let toggleController: BarToggleController
    private var observation: NSKeyValueObservation?

    init(toggleController: BarToggleController) {
        self.toggleController = toggleController
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        if let button = statusItem.button {
            button.title = "‹"
            button.action = #selector(handleClick)
            button.target = self
        }

        // Observe isCollapsed to update chevron direction
        // Using a simple polling approach since @Published + Combine
        // would require more wiring for an AppKit target
    }

    @objc private func handleClick() {
        toggleController.toggle()
        updateChevron()
    }

    func updateChevron() {
        statusItem.button?.title = toggleController.isCollapsed ? "‹" : "›"
    }
}
```

**Step 2: Wire into MacBarHidderApp**

Modify `MacBarHidder/App/MacBarHidderApp.swift`. Add the separator as a property created when permission is ready:

```swift
@main
struct MacBarHidderApp: App {
    private let ruleStore = RuleStore(defaults: .standard)
    private let axClient = SystemAXMenuBarClient()
    @StateObject private var permissionController: AppPermissionStateController
    @StateObject private var toggleController: BarToggleController

    private var separatorItem: SeparatorStatusItem?

    init() {
        let ruleStore = RuleStore(defaults: .standard)
        let axClient = SystemAXMenuBarClient()
        let coordinator = DragCoordinator(axClient: axClient, ruleStore: ruleStore)

        self._ruleStore = ruleStore  // won't work — need to restructure

        // NOTE: Since App struct properties can't reference each other,
        // use a class-based AppController to hold shared state.
        // See step 3 for the restructured approach.
    }
    // ...
}
```

**Actually — restructure with AppController (simpler):**

The SwiftUI `App` struct has limitations for holding interconnected mutable state. Create an `AppController` class instead:

```swift
// Replace MacBarHidderApp.swift contents:
import ApplicationServices
import AppKit
import SwiftUI

@MainActor
final class AppController: ObservableObject {
    let ruleStore = RuleStore(defaults: .standard)
    let axClient = SystemAXMenuBarClient()
    lazy var inventoryService = MenuBarInventoryService(client: axClient)
    lazy var dragCoordinator = DragCoordinator(axClient: axClient, ruleStore: ruleStore)
    lazy var toggleController = BarToggleController(
        dragCoordinator: dragCoordinator,
        ruleStore: ruleStore
    )
    let permissionController: AppPermissionStateController
    private var separatorItem: SeparatorStatusItem?

    init() {
        self.permissionController = AppPermissionStateController(
            gate: PermissionGate(checkIsTrusted: { AXIsProcessTrusted() })
        )
    }

    func setupSeparator() {
        guard separatorItem == nil else { return }
        separatorItem = SeparatorStatusItem(toggleController: toggleController)
    }
}

@main
struct MacBarHidderApp: App {
    @StateObject private var controller = AppController()

    var body: some Scene {
        WindowGroup {
            Group {
                switch controller.permissionController.state {
                case .needsPermission:
                    PermissionOnboardingView(
                        viewModel: PermissionOnboardingViewModel(openSettings: {
                            AccessibilitySettings.open()
                        })
                    )
                case .ready:
                    HiddenBarView(
                        viewModel: HiddenBarViewModel(
                            ruleStore: controller.ruleStore,
                            inventoryService: controller.inventoryService,
                            dragCoordinator: controller.dragCoordinator
                        )
                    )
                    .onAppear {
                        controller.setupSeparator()
                    }
                }
            }
            .onAppear {
                controller.permissionController.refresh()
            }
            .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
                controller.permissionController.refresh()
            }
        }
    }
}
```

**Step 3: Run all tests to make sure nothing broke**

Expected: ALL PASS

**Step 4: Manual test**

Build and run:
```bash
xcodegen generate
env -i HOME="$HOME" PATH="/usr/bin:/bin:/usr/sbin:/sbin:/Applications/Xcode.app/Contents/Developer/usr/bin" DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild -project MacBarHidder.xcodeproj -scheme MacBarHidder -configuration Debug -derivedDataPath .build build
pkill -f MacBarHidder; sleep 0.5
rm -rf /Applications/MacBarHidder.app
cp -R .build/Build/Products/Debug/MacBarHidder.app /Applications/MacBarHidder.app
open /Applications/MacBarHidder.app
```

Verify: chevron `‹` appears in menu bar. Clicking it toggles to `›` and back.

**Step 5: Commit**

```bash
git add MacBarHidder/App/StatusItem/SeparatorStatusItem.swift MacBarHidder/App/MacBarHidderApp.swift
git commit -m "feat: add chevron separator NSStatusItem and AppController"
```

---

### Task 5: Wire auto-collapse on click-away

**Files:**
- Modify: `MacBarHidder/App/Toggle/BarToggleController.swift`

**Step 1: Write failing test**

Add to `BarToggleControllerTests.swift`:

```swift
func test_collapseOnResign_collapsesWhenExpanded() {
    let ax = RecordingAXClient(items: [.movable("a")])
    let store = InMemoryRuleStore(hiddenIDs: ["a"])
    let coordinator = DragCoordinator(axClient: ax, ruleStore: store)
    let sut = BarToggleController(
        dragCoordinator: coordinator,
        ruleStore: store,
        autoCollapseDelay: 0
    )

    sut.toggle() // expand
    XCTAssertFalse(sut.isCollapsed)

    sut.handleAppDidResignActive()

    XCTAssertTrue(sut.isCollapsed)
}
```

**Step 2: Run to verify failure**

Expected: FAIL — `handleAppDidResignActive` doesn't exist

**Step 3: Add method to BarToggleController**

Add to `BarToggleController`:

```swift
func handleAppDidResignActive() {
    guard !isCollapsed else { return }
    collapse()
}
```

**Step 4: Wire in MacBarHidderApp**

Add to the `.onReceive` block in `MacBarHidderApp`, alongside the existing `didBecomeActive`:

```swift
.onReceive(NotificationCenter.default.publisher(for: NSApplication.didResignActiveNotification)) { _ in
    controller.toggleController.handleAppDidResignActive()
}
```

**Step 5: Run tests**

Expected: ALL PASS

**Step 6: Commit**

```bash
git add MacBarHidder/App/Toggle/BarToggleController.swift MacBarHidderTests/BarToggleControllerTests.swift MacBarHidder/App/MacBarHidderApp.swift
git commit -m "feat: auto-collapse hidden items when app loses focus"
```

---

### Task 6: End-to-end manual verification

**No code changes.** Build, install, and manually verify the full flow.

**Step 1: Build and install**

```bash
xcodegen generate
env -i HOME="$HOME" PATH="/usr/bin:/bin:/usr/sbin:/sbin:/Applications/Xcode.app/Contents/Developer/usr/bin" DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild -project MacBarHidder.xcodeproj -scheme MacBarHidder -configuration Debug -derivedDataPath .build build
pkill -f MacBarHidder; sleep 0.5
rm -rf /Applications/MacBarHidder.app
cp -R .build/Build/Products/Debug/MacBarHidder.app /Applications/MacBarHidder.app
open /Applications/MacBarHidder.app
```

**Step 2: Verify checklist**

- [ ] App launches, shows permission onboarding if needed
- [ ] After granting AX permission, main UI appears
- [ ] Chevron `‹` appears in menu bar
- [ ] Menu bar items are listed in the two-column view
- [ ] Clicking "Hide" on an item moves it off-screen (or persists rule if AX move fails on that item)
- [ ] Clicking chevron toggles to `›`, hidden items reappear in menu bar
- [ ] After 3 seconds, items auto-collapse and chevron returns to `‹`
- [ ] Clicking away from the app collapses hidden items
- [ ] Clicking chevron again re-expands
- [ ] Persisted state survives app restart

**Step 3: Commit any fixups needed, then final commit**

```bash
git add -A && git commit -m "chore: end-to-end verification complete"
```
