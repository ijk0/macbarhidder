import XCTest
@testable import MacBarHidder

@MainActor
final class DropdownPanelControllerTests: XCTestCase {

    func test_isShowing_initiallyFalse() {
        let sut = DropdownPanelController()
        XCTAssertFalse(sut.isShowing)
    }

    func test_dismiss_setsIsShowingFalse() {
        let sut = DropdownPanelController()
        sut.dismiss()
        XCTAssertFalse(sut.isShowing)
    }
}
