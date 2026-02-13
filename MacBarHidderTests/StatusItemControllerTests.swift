import XCTest
@testable import MacBarHidder

final class StatusItemControllerTests: XCTestCase {
    func test_refreshAction_triggersInventoryRescan() {
        let inventory = MockInventoryService()
        let sut = StatusItemController(inventory: inventory)

        sut.didTapRefresh()

        XCTAssertEqual(inventory.refreshCallCount, 1)
    }
}

private final class MockInventoryService: InventoryRefreshing {
    private(set) var refreshCallCount = 0

    func refresh() {
        refreshCallCount += 1
    }
}
