import XCTest
@testable import MacBarHidder

final class RuleStoreTests: XCTestCase {
    func test_roundTrip_hideUnhideAndOrder_persists() throws {
        let store = RuleStore(defaults: UserDefaults(suiteName: UUID().uuidString)!)
        store.setHidden(id: "itemA", hidden: true)
        store.setOrder(["itemA", "itemB"])

        let reloaded = RuleStore(defaults: store.defaults)
        XCTAssertTrue(reloaded.isHidden("itemA"))
        XCTAssertEqual(reloaded.hiddenOrder(), ["itemA", "itemB"])

        reloaded.setHidden(id: "itemA", hidden: false)
        XCTAssertFalse(reloaded.isHidden("itemA"))
    }

    func test_autoCollapseDelay_defaultsTo3() {
        let defaults = UserDefaults(suiteName: UUID().uuidString)!
        let sut = RuleStore(defaults: defaults)
        XCTAssertEqual(sut.autoCollapseDelay, 3.0)
    }

    func test_autoCollapseDelay_roundTrips() {
        let defaults = UserDefaults(suiteName: UUID().uuidString)!
        let sut = RuleStore(defaults: defaults)
        sut.autoCollapseDelay = 7.0
        XCTAssertEqual(sut.autoCollapseDelay, 7.0)
    }
}
