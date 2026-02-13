import XCTest
@testable import MacBarHidder

@MainActor
final class BarToggleControllerTests: XCTestCase {
    func test_initialState_isCollapsed() {
        let sut = makeController(items: [], hiddenIDs: [])
        XCTAssertTrue(sut.isCollapsed)
    }

    func test_toggle_fromCollapsed_expandsAndMovesItemsToMainBar() {
        let ax = RecordingAXClient(items: [.movable("a")])
        let store = InMemoryRuleStore(hiddenIDs: ["a"], order: ["a"])
        let coordinator = DragCoordinator(axClient: ax, ruleStore: store)
        let sut = BarToggleController(
            dragCoordinator: coordinator,
            ruleStore: store,
            autoCollapseDelay: 0
        )

        sut.toggle()

        XCTAssertFalse(sut.isCollapsed)
        XCTAssertTrue(ax.moveToMainBarCalled)
    }

    func test_toggle_fromExpanded_collapsesAndMovesItemsToHiddenBar() {
        let ax = RecordingAXClient(items: [.movable("a")])
        let store = InMemoryRuleStore(hiddenIDs: ["a"], order: ["a"])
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
        let store = InMemoryRuleStore(hiddenIDs: ["a"], order: ["a"])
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

    func test_collapseOnResign_collapsesWhenExpanded() {
        let ax = RecordingAXClient(items: [.movable("a")])
        let store = InMemoryRuleStore(hiddenIDs: ["a"], order: ["a"])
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

    func test_collapseOnResign_doesNothingWhenAlreadyCollapsed() {
        let ax = RecordingAXClient(items: [])
        let store = InMemoryRuleStore(hiddenIDs: [], order: [])
        let coordinator = DragCoordinator(axClient: ax, ruleStore: store)
        let sut = BarToggleController(
            dragCoordinator: coordinator,
            ruleStore: store,
            autoCollapseDelay: 0
        )

        sut.handleAppDidResignActive()

        XCTAssertTrue(sut.isCollapsed)
        XCTAssertFalse(ax.moveToHiddenBarCalled)
    }

    // MARK: - Helpers

    private func makeController(items: [InventoryItem], hiddenIDs: Set<String>) -> BarToggleController {
        let ax = RecordingAXClient(items: items)
        let store = InMemoryRuleStore(hiddenIDs: hiddenIDs, order: [])
        let coordinator = DragCoordinator(axClient: ax, ruleStore: store)
        return BarToggleController(dragCoordinator: coordinator, ruleStore: store, autoCollapseDelay: 0)
    }
}

@MainActor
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
    private var order: [String]

    init(hiddenIDs: Set<String> = [], order: [String] = []) {
        self.hiddenIDs = hiddenIDs
        self.order = order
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
