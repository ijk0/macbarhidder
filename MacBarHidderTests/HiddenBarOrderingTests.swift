import XCTest
@testable import MacBarHidder

final class HiddenBarOrderingTests: XCTestCase {
    func test_reorder_hiddenItems_updatesStoreOrder() {
        let store = InMemoryRuleStore(hiddenOrder: ["a", "b", "c"])
        let vm = HiddenBarViewModel(ruleStore: store)

        vm.move(from: IndexSet(integer: 2), to: 0)

        XCTAssertEqual(store.hiddenOrder(), ["c", "a", "b"])
    }
}

private final class InMemoryRuleStore: HiddenRuleStore {
    private var hidden: Set<String> = []
    private var order: [String]

    init(hiddenOrder: [String]) {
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
