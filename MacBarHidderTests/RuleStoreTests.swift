import XCTest
@testable import MacBarHidder

final class RuleStoreTests: XCTestCase {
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
}
