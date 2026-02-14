import XCTest
@testable import MacBarHidder

@MainActor
final class BarToggleControllerTests: XCTestCase {

    func test_initialState_isCollapsed() {
        let sut = BarToggleController(autoCollapseDelay: 0)
        XCTAssertTrue(sut.isCollapsed)
    }

    func test_toggle_fromCollapsed_expands() {
        let sut = BarToggleController(autoCollapseDelay: 0)
        sut.toggle()
        XCTAssertFalse(sut.isCollapsed)
    }

    func test_toggle_fromExpanded_collapses() {
        let sut = BarToggleController(autoCollapseDelay: 0)
        sut.toggle()
        sut.toggle()
        XCTAssertTrue(sut.isCollapsed)
    }

    func test_autoCollapse_collapsesAfterDelay() {
        let sut = BarToggleController(autoCollapseDelay: 0.1)
        sut.toggle()
        XCTAssertFalse(sut.isCollapsed)

        let exp = expectation(description: "auto-collapse")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { exp.fulfill() }
        wait(for: [exp], timeout: 1)

        XCTAssertTrue(sut.isCollapsed)
    }

    func test_handleAppDidResignActive_collapsesWhenExpanded() {
        let sut = BarToggleController(autoCollapseDelay: 0)
        sut.toggle()
        sut.handleAppDidResignActive()
        XCTAssertTrue(sut.isCollapsed)
    }

    func test_handleAppDidResignActive_nothingWhenCollapsed() {
        let sut = BarToggleController(autoCollapseDelay: 0)
        sut.handleAppDidResignActive()
        XCTAssertTrue(sut.isCollapsed)
    }

    func test_autoCollapse_usesRuleStoreDelay() {
        let defaults = UserDefaults(suiteName: UUID().uuidString)!
        let store = RuleStore(defaults: defaults)
        store.autoCollapseDelay = 0.1
        let sut = BarToggleController(ruleStore: store)
        sut.toggle()
        XCTAssertFalse(sut.isCollapsed)

        let exp = expectation(description: "auto-collapse")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { exp.fulfill() }
        wait(for: [exp], timeout: 1)

        XCTAssertTrue(sut.isCollapsed)
    }
}
