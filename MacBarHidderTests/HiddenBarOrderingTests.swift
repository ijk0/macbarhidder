import XCTest
@testable import MacBarHidder

@MainActor
final class HiddenBarOrderingTests: XCTestCase {
    func test_reorder_hiddenItems_updatesStoreOrder() {
        let store = InMemoryRuleStore(
            hidden: ["a", "b", "c"],
            hiddenOrder: ["a", "b", "c"]
        )
        let inventory = StubInventoryService(items: [
            InventoryItem(id: "a", title: "A", owningAppBundleID: nil, isMovable: true, position: nil),
            InventoryItem(id: "b", title: "B", owningAppBundleID: nil, isMovable: true, position: nil),
            InventoryItem(id: "c", title: "C", owningAppBundleID: nil, isMovable: true, position: nil),
        ])
        let vm = HiddenBarViewModel(ruleStore: store, inventoryService: inventory)
        vm.refresh()

        vm.move(from: IndexSet(integer: 2), to: 0)

        XCTAssertEqual(store.hiddenOrder(), ["c", "a", "b"])
    }

    func test_move_doesNothing_whenHiddenListIsEmpty() {
        let store = InMemoryRuleStore(hidden: [], hiddenOrder: [])
        let vm = HiddenBarViewModel(ruleStore: store)
        vm.refresh()

        vm.move(from: IndexSet(integer: 0), to: 1)

        XCTAssertEqual(store.hiddenOrder(), [])
    }
}

@MainActor
private final class StubInventoryService: InventorySnapshotting {
    let items: [InventoryItem]
    init(items: [InventoryItem]) { self.items = items }
    func snapshot(includeUnmovable: Bool) -> [InventoryItem] { items }
}

private final class InMemoryRuleStore: HiddenRuleStore {
    private var hidden: Set<String>
    private var order: [String]

    init(hidden: Set<String> = [], hiddenOrder: [String]) {
        self.hidden = hidden
        self.order = hiddenOrder
    }

    func setHidden(id: String, hidden: Bool) {
        if hidden {
            self.hidden.insert(id)
        } else {
            self.hidden.remove(id)
        }
    }

    func isHidden(_ id: String) -> Bool {
        hidden.contains(id)
    }

    func setOrder(_ ids: [String]) {
        order = ids
    }

    func hiddenOrder() -> [String] {
        order
    }
}
