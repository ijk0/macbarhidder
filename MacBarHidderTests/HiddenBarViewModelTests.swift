import XCTest
@testable import MacBarHidder

@MainActor
final class HiddenBarViewModelTests: XCTestCase {
    func test_refresh_partitions_visibleAndHidden_itemsUsingRuleStore() {
        let store = TestRuleStore(hiddenIDs: ["b"])
        let inventory = MockInventoryService(items: [
            .item("a", title: "A"),
            .item("b", title: "B")
        ])
        let vm = HiddenBarViewModel(ruleStore: store, inventoryService: inventory)

        vm.refresh()

        XCTAssertEqual(vm.visibleItems.map(\.id), ["a"])
        XCTAssertEqual(vm.hiddenItems.map(\.id), ["b"])
    }

    func test_hide_setsRuleAndMovesItemToHiddenList() {
        let store = TestRuleStore(hiddenIDs: [])
        let items: [InventoryItem] = [.item("a", title: "A")]
        let axClient = MockDragAXClient(items: items, moveResult: .success)
        let inventory = MockInventoryService(items: items)
        let coordinator = DragCoordinator(axClient: axClient, ruleStore: store)
        let vm = HiddenBarViewModel(ruleStore: store, inventoryService: inventory, dragCoordinator: coordinator)
        vm.refresh()

        vm.hide(itemID: "a")

        XCTAssertTrue(store.isHidden("a"))
        XCTAssertEqual(vm.hiddenItems.map(\.id), ["a"])
        XCTAssertTrue(vm.visibleItems.isEmpty)
    }

    func test_unhide_clearsRuleAndMovesItemToVisibleList() {
        let store = TestRuleStore(hiddenIDs: ["a"])
        let items: [InventoryItem] = [.item("a", title: "A")]
        let axClient = MockDragAXClient(items: items, moveResult: .success)
        let inventory = MockInventoryService(items: items)
        let coordinator = DragCoordinator(axClient: axClient, ruleStore: store)
        let vm = HiddenBarViewModel(ruleStore: store, inventoryService: inventory, dragCoordinator: coordinator)
        vm.refresh()

        vm.unhide(itemID: "a")

        XCTAssertFalse(store.isHidden("a"))
        XCTAssertTrue(vm.hiddenItems.isEmpty)
        XCTAssertEqual(vm.visibleItems.map(\.id), ["a"])
    }

    func test_hide_reportsError_whenDragFails() {
        let store = TestRuleStore(hiddenIDs: [])
        let items: [InventoryItem] = [.item("a", title: "A")]
        let axClient = MockDragAXClient(items: items, moveResult: .failed("AX unavailable"))
        let inventory = MockInventoryService(items: items)
        let coordinator = DragCoordinator(axClient: axClient, ruleStore: store)
        let vm = HiddenBarViewModel(ruleStore: store, inventoryService: inventory, dragCoordinator: coordinator)
        vm.refresh()

        vm.hide(itemID: "a")

        XCTAssertEqual(vm.lastError, "AX unavailable")
        XCTAssertFalse(store.isHidden("a"))
    }
}

@MainActor
private final class MockDragAXClient: DragAXClient {
    let items: [InventoryItem]
    let moveResult: DragResult

    init(items: [InventoryItem], moveResult: DragResult) {
        self.items = items
        self.moveResult = moveResult
    }

    func listItems() -> [InventoryItem] { items }
    func moveToHiddenBar(itemID: String) -> DragResult { moveResult }
    func moveToMainBar(itemID: String) -> DragResult { moveResult }
}

@MainActor
private final class MockInventoryService: InventorySnapshotting {
    let items: [InventoryItem]

    init(items: [InventoryItem]) {
        self.items = items
    }

    func snapshot(includeUnmovable: Bool) -> [InventoryItem] {
        items
    }
}

private final class TestRuleStore: HiddenRuleStore {
    private var hiddenIDs: Set<String>
    private var order: [String]

    init(hiddenIDs: [String], order: [String] = []) {
        self.hiddenIDs = Set(hiddenIDs)
        self.order = order
    }

    func setHidden(id: String, hidden: Bool) {
        if hidden {
            hiddenIDs.insert(id)
        } else {
            hiddenIDs.remove(id)
        }
    }

    func isHidden(_ id: String) -> Bool {
        hiddenIDs.contains(id)
    }

    func setOrder(_ ids: [String]) {
        order = ids
    }

    func hiddenOrder() -> [String] {
        order
    }
}

private extension InventoryItem {
    static func item(_ id: String, title: String) -> InventoryItem {
        InventoryItem(id: id, title: title, owningAppBundleID: nil, isMovable: true, position: nil)
    }
}
