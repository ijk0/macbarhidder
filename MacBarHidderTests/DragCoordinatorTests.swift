import XCTest
@testable import MacBarHidder

@MainActor
final class DragCoordinatorTests: XCTestCase {
    func test_hide_updatesAXAndRuleStore_onSuccess() {
        let ax = MockAXMenuBarClient(items: [.movable("itemA")])
        let store = InMemoryRuleStore()
        let sut = DragCoordinator(axClient: ax, ruleStore: store)

        let result = sut.hide(itemID: "itemA")

        XCTAssertEqual(result, .success)
        XCTAssertTrue(store.isHidden("itemA"))
    }
}

@MainActor
private final class MockAXMenuBarClient: DragAXClient {
    let items: [InventoryItem]

    init(items: [InventoryItem]) {
        self.items = items
    }

    func listItems() -> [InventoryItem] {
        items
    }

    func moveToHiddenBar(itemID: String) -> DragResult {
        .success
    }

    func moveToMainBar(itemID: String) -> DragResult {
        .success
    }
}

private final class InMemoryRuleStore: HiddenRuleStore {
    private var hiddenIDs: Set<String> = []
    private var order: [String] = []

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
    static func movable(_ id: String) -> InventoryItem {
        InventoryItem(id: id, title: id, owningAppBundleID: nil, isMovable: true, position: nil)
    }
}
