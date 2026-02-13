# MacBarHidder V1 Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Build a minimal Bartender-like macOS app that hides selected menu bar icons into a secondary bar, supports drag-and-drop hide/unhide, and persists hidden-bar ordering.

**Architecture:** Use a small SwiftUI/AppKit menu bar app with testable core services. AX interactions are isolated behind a protocol-driven adapter so business logic (`PermissionGate`, `RuleStore`, `DragCoordinator`) can be tested with mocks. UI surfaces include permission onboarding, a hidden-bar overlay window, and a status-item control menu.

**Tech Stack:** Swift 6, SwiftUI, AppKit, Accessibility (AXUIElement), XCTest, XcodeGen + xcodebuild.

---

### Task 1: Bootstrap project and permission state machine

**Files:**
- Create: `project.yml`
- Create: `MacBarHidder/App/MacBarHidderApp.swift`
- Create: `MacBarHidder/Core/Permission/PermissionGate.swift`
- Create: `MacBarHidderTests/PermissionGateTests.swift`

**Step 1: Write the failing test**

```swift
import XCTest
@testable import MacBarHidder

final class PermissionGateTests: XCTestCase {
    func test_initialState_isNeedsPermission_whenAccessibilityDenied() {
        let gate = PermissionGate(checkIsTrusted: { false })
        XCTAssertEqual(gate.state, .needsPermission)
    }
}
```

**Step 2: Run test to verify it fails**

Run: `xcodegen generate && xcodebuild -project MacBarHidder.xcodeproj -scheme MacBarHidder -destination 'platform=macOS' test -only-testing:MacBarHidderTests/PermissionGateTests/test_initialState_isNeedsPermission_whenAccessibilityDenied`
Expected: FAIL with compile errors (`PermissionGate` not found).

**Step 3: Write minimal implementation**

```swift
enum PermissionState { case needsPermission, ready }

final class PermissionGate {
    private let checkIsTrusted: () -> Bool
    init(checkIsTrusted: @escaping () -> Bool) {
        self.checkIsTrusted = checkIsTrusted
    }
    var state: PermissionState {
        checkIsTrusted() ? .ready : .needsPermission
    }
}
```

**Step 4: Run test to verify it passes**

Run: same `xcodebuild ... -only-testing:...PermissionGateTests...`
Expected: PASS.

**Step 5: Commit**

```bash
git add project.yml MacBarHidder/App/MacBarHidderApp.swift MacBarHidder/Core/Permission/PermissionGate.swift MacBarHidderTests/PermissionGateTests.swift
git commit -m "chore: bootstrap app and permission gate state machine"
```

### Task 2: Add rule persistence for hidden list and order

**Files:**
- Create: `MacBarHidder/Core/Models/ManagedMenuItem.swift`
- Create: `MacBarHidder/Core/Rules/RuleStore.swift`
- Create: `MacBarHidderTests/RuleStoreTests.swift`

**Step 1: Write the failing test**

```swift
func test_roundTrip_hideUnhideAndOrder_persists() throws {
    let store = RuleStore(defaults: UserDefaults(suiteName: "RuleStoreTests")!)
    store.setHidden(id: "itemA", hidden: true)
    store.setOrder(["itemA", "itemB"])

    let reloaded = RuleStore(defaults: store.defaults)
    XCTAssertTrue(reloaded.isHidden("itemA"))
    XCTAssertEqual(reloaded.hiddenOrder(), ["itemA", "itemB"])

    reloaded.setHidden(id: "itemA", hidden: false)
    XCTAssertFalse(reloaded.isHidden("itemA"))
}
```

**Step 2: Run test to verify it fails**

Run: `xcodebuild -project MacBarHidder.xcodeproj -scheme MacBarHidder -destination 'platform=macOS' test -only-testing:MacBarHidderTests/RuleStoreTests`
Expected: FAIL with missing `RuleStore` / `ManagedMenuItem`.

**Step 3: Write minimal implementation**

```swift
struct ManagedMenuItem: Codable, Hashable {
    let id: String
    let title: String
    let owningAppBundleID: String?
    var isHidden: Bool
    var hiddenOrder: Int?
}

final class RuleStore {
    let defaults: UserDefaults
    // hidden set + ordered ids backed by UserDefaults keys
}
```

**Step 4: Run test to verify it passes**

Run: same `xcodebuild ... -only-testing:MacBarHidderTests/RuleStoreTests`
Expected: PASS.

**Step 5: Commit**

```bash
git add MacBarHidder/Core/Models/ManagedMenuItem.swift MacBarHidder/Core/Rules/RuleStore.swift MacBarHidderTests/RuleStoreTests.swift
git commit -m "feat: persist hidden menu item rules and order"
```

### Task 3: Inventory discovery with AX adapter boundary

**Files:**
- Create: `MacBarHidder/Core/Inventory/AXMenuBarClient.swift`
- Create: `MacBarHidder/Core/Inventory/MenuBarInventoryService.swift`
- Create: `MacBarHidderTests/MenuBarInventoryServiceTests.swift`

**Step 1: Write the failing test**

```swift
func test_snapshot_filters_unmovable_items_whenRequested() {
    let client = MockAXMenuBarClient(items: [
        .init(id: "a", title: "A", owningAppBundleID: "app.a", isMovable: true),
        .init(id: "b", title: "B", owningAppBundleID: "app.b", isMovable: false)
    ])
    let service = MenuBarInventoryService(client: client)

    let movableOnly = service.snapshot(includeUnmovable: false)
    XCTAssertEqual(movableOnly.map(\.id), ["a"])
}
```

**Step 2: Run test to verify it fails**

Run: `xcodebuild -project MacBarHidder.xcodeproj -scheme MacBarHidder -destination 'platform=macOS' test -only-testing:MacBarHidderTests/MenuBarInventoryServiceTests`
Expected: FAIL with missing service/protocol types.

**Step 3: Write minimal implementation**

```swift
protocol AXMenuBarClient {
    func listItems() -> [InventoryItem]
}

final class MenuBarInventoryService {
    func snapshot(includeUnmovable: Bool) -> [InventoryItem] { ... }
}
```

**Step 4: Run test to verify it passes**

Run: same `xcodebuild ... -only-testing:MacBarHidderTests/MenuBarInventoryServiceTests`
Expected: PASS.

**Step 5: Commit**

```bash
git add MacBarHidder/Core/Inventory/AXMenuBarClient.swift MacBarHidder/Core/Inventory/MenuBarInventoryService.swift MacBarHidderTests/MenuBarInventoryServiceTests.swift
git commit -m "feat: add inventory service with AX adapter boundary"
```

### Task 4: DragCoordinator behavior for hide, unhide, and reorder

**Files:**
- Create: `MacBarHidder/Core/Drag/DragCoordinator.swift`
- Create: `MacBarHidderTests/DragCoordinatorTests.swift`

**Step 1: Write the failing test**

```swift
func test_hide_updatesAXAndRuleStore_onSuccess() {
    let ax = MockAXMenuBarClient(items: [.movable("itemA")])
    let store = InMemoryRuleStore()
    let sut = DragCoordinator(axClient: ax, ruleStore: store)

    let result = sut.hide(itemID: "itemA")

    XCTAssertEqual(result, .success)
    XCTAssertTrue(store.isHidden("itemA"))
}
```

**Step 2: Run test to verify it fails**

Run: `xcodebuild -project MacBarHidder.xcodeproj -scheme MacBarHidder -destination 'platform=macOS' test -only-testing:MacBarHidderTests/DragCoordinatorTests`
Expected: FAIL because `DragCoordinator` is missing.

**Step 3: Write minimal implementation**

```swift
enum DragResult { case success, itemNotMovable, permissionDenied, failed(String) }

final class DragCoordinator {
    func hide(itemID: String) -> DragResult { ... }
    func unhide(itemID: String) -> DragResult { ... }
    func reorderHidden(ids: [String]) { ... }
}
```

**Step 4: Run test to verify it passes**

Run: same `xcodebuild ... -only-testing:MacBarHidderTests/DragCoordinatorTests`
Expected: PASS.

**Step 5: Commit**

```bash
git add MacBarHidder/Core/Drag/DragCoordinator.swift MacBarHidderTests/DragCoordinatorTests.swift
git commit -m "feat: implement drag coordinator hide unhide reorder logic"
```

### Task 5: Permission onboarding UI and app-state wiring

**Files:**
- Create: `MacBarHidder/App/Views/PermissionOnboardingView.swift`
- Modify: `MacBarHidder/App/MacBarHidderApp.swift`
- Create: `MacBarHidderTests/PermissionOnboardingViewModelTests.swift`

**Step 1: Write the failing test**

```swift
func test_permissionCTA_requestsSystemSettings_whenNotTrusted() {
    let vm = PermissionOnboardingViewModel(openSettings: { opened = true })
    vm.didTapGrantAccess()
    XCTAssertTrue(opened)
}
```

**Step 2: Run test to verify it fails**

Run: `xcodebuild -project MacBarHidder.xcodeproj -scheme MacBarHidder -destination 'platform=macOS' test -only-testing:MacBarHidderTests/PermissionOnboardingViewModelTests`
Expected: FAIL due to missing view model.

**Step 3: Write minimal implementation**

```swift
final class PermissionOnboardingViewModel: ObservableObject {
    private let openSettings: () -> Void
    func didTapGrantAccess() { openSettings() }
}
```

**Step 4: Run test to verify it passes**

Run: same `xcodebuild ... -only-testing:MacBarHidderTests/PermissionOnboardingViewModelTests`
Expected: PASS.

**Step 5: Commit**

```bash
git add MacBarHidder/App/Views/PermissionOnboardingView.swift MacBarHidder/App/MacBarHidderApp.swift MacBarHidderTests/PermissionOnboardingViewModelTests.swift
git commit -m "feat: add accessibility permission onboarding flow"
```

### Task 6: Hidden bar overlay window and reorder UI

**Files:**
- Create: `MacBarHidder/App/HiddenBar/HiddenBarWindowController.swift`
- Create: `MacBarHidder/App/HiddenBar/HiddenBarView.swift`
- Create: `MacBarHidderTests/HiddenBarOrderingTests.swift`

**Step 1: Write the failing test**

```swift
func test_reorder_hiddenItems_updatesStoreOrder() {
    let store = InMemoryRuleStore(hiddenOrder: ["a", "b", "c"])
    let vm = HiddenBarViewModel(ruleStore: store)

    vm.move(from: IndexSet(integer: 2), to: 0)

    XCTAssertEqual(store.hiddenOrder(), ["c", "a", "b"])
}
```

**Step 2: Run test to verify it fails**

Run: `xcodebuild -project MacBarHidder.xcodeproj -scheme MacBarHidder -destination 'platform=macOS' test -only-testing:MacBarHidderTests/HiddenBarOrderingTests`
Expected: FAIL because hidden bar view model is missing.

**Step 3: Write minimal implementation**

```swift
final class HiddenBarViewModel: ObservableObject {
    func move(from source: IndexSet, to destination: Int) { ... }
}
```

**Step 4: Run test to verify it passes**

Run: same `xcodebuild ... -only-testing:MacBarHidderTests/HiddenBarOrderingTests`
Expected: PASS.

**Step 5: Commit**

```bash
git add MacBarHidder/App/HiddenBar/HiddenBarWindowController.swift MacBarHidder/App/HiddenBar/HiddenBarView.swift MacBarHidderTests/HiddenBarOrderingTests.swift
git commit -m "feat: add hidden bar overlay and reordering"
```

### Task 7: Status item controls and refresh wiring

**Files:**
- Create: `MacBarHidder/App/StatusItem/StatusItemController.swift`
- Modify: `MacBarHidder/App/MacBarHidderApp.swift`
- Create: `MacBarHidderTests/StatusItemControllerTests.swift`

**Step 1: Write the failing test**

```swift
func test_refreshAction_triggersInventoryRescan() {
    let inventory = MockInventoryService()
    let sut = StatusItemController(inventory: inventory)

    sut.didTapRefresh()

    XCTAssertEqual(inventory.refreshCallCount, 1)
}
```

**Step 2: Run test to verify it fails**

Run: `xcodebuild -project MacBarHidder.xcodeproj -scheme MacBarHidder -destination 'platform=macOS' test -only-testing:MacBarHidderTests/StatusItemControllerTests`
Expected: FAIL due to missing status item controller.

**Step 3: Write minimal implementation**

```swift
final class StatusItemController {
    func didTapRefresh() { inventory.refresh() }
}
```

**Step 4: Run test to verify it passes**

Run: same `xcodebuild ... -only-testing:MacBarHidderTests/StatusItemControllerTests`
Expected: PASS.

**Step 5: Commit**

```bash
git add MacBarHidder/App/StatusItem/StatusItemController.swift MacBarHidder/App/MacBarHidderApp.swift MacBarHidderTests/StatusItemControllerTests.swift
git commit -m "feat: add status item controls and refresh action"
```

### Task 8: Real AX adapter integration + failure rollback coverage

**Files:**
- Create: `MacBarHidder/Core/Inventory/SystemAXMenuBarClient.swift`
- Modify: `MacBarHidder/Core/Drag/DragCoordinator.swift`
- Create: `MacBarHidderTests/DragFailureRollbackTests.swift`

**Step 1: Write the failing test**

```swift
func test_hide_failure_doesNotPersistHiddenFlag() {
    let ax = MockAXMenuBarClient(failMoveForID: "itemA")
    let store = InMemoryRuleStore()
    let sut = DragCoordinator(axClient: ax, ruleStore: store)

    let result = sut.hide(itemID: "itemA")

    XCTAssertNotEqual(result, .success)
    XCTAssertFalse(store.isHidden("itemA"))
}
```

**Step 2: Run test to verify it fails**

Run: `xcodebuild -project MacBarHidder.xcodeproj -scheme MacBarHidder -destination 'platform=macOS' test -only-testing:MacBarHidderTests/DragFailureRollbackTests`
Expected: FAIL because rollback behavior is missing.

**Step 3: Write minimal implementation**

```swift
func hide(itemID: String) -> DragResult {
    let moveResult = axClient.moveToHiddenBar(itemID: itemID)
    guard moveResult == .success else { return .failed("move failed") }
    ruleStore.setHidden(id: itemID, hidden: true)
    return .success
}
```

**Step 4: Run test to verify it passes**

Run: same `xcodebuild ... -only-testing:MacBarHidderTests/DragFailureRollbackTests`
Expected: PASS.

**Step 5: Commit**

```bash
git add MacBarHidder/Core/Inventory/SystemAXMenuBarClient.swift MacBarHidder/Core/Drag/DragCoordinator.swift MacBarHidderTests/DragFailureRollbackTests.swift
git commit -m "feat: integrate AX client and rollback failed hide operations"
```

### Task 9: End-to-end verification and developer runbook

**Files:**
- Create: `docs/testing/manual-checklist.md`
- Create: `README.md`

**Step 1: Write the failing test**

```swift
func test_manualChecklist_exists() {
    XCTAssertTrue(FileManager.default.fileExists(atPath: "docs/testing/manual-checklist.md"))
}
```

**Step 2: Run test to verify it fails**

Run: `xcodebuild -project MacBarHidder.xcodeproj -scheme MacBarHidder -destination 'platform=macOS' test -only-testing:MacBarHidderTests/ProjectSanityTests/test_manualChecklist_exists`
Expected: FAIL because checklist file is missing.

**Step 3: Write minimal implementation**

```markdown
# Manual Checklist
1. Grant accessibility permission.
2. Hide icon A into hidden bar.
3. Reorder hidden icons.
4. Unhide icon A.
5. Restart app and verify persistence.
```

**Step 4: Run test to verify it passes**

Run: same `xcodebuild ... -only-testing:MacBarHidderTests/ProjectSanityTests/test_manualChecklist_exists`
Expected: PASS.

**Step 5: Commit**

```bash
git add docs/testing/manual-checklist.md README.md
git commit -m "docs: add runbook and manual verification checklist"
```

## Global Verification (after Task 9)
1. Run: `xcodebuild -project MacBarHidder.xcodeproj -scheme MacBarHidder -destination 'platform=macOS' test`
Expected: all tests PASS.
2. Run app and execute `docs/testing/manual-checklist.md` fully.
3. Record unsupported icons and AX failures in README known limitations.
