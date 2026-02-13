import XCTest
@testable import MacBarHidder

final class AppPermissionStateControllerTests: XCTestCase {
    func test_init_readsGateState() {
        let gate = PermissionGate(checkIsTrusted: { false })

        let controller = AppPermissionStateController(gate: gate)

        XCTAssertEqual(controller.state, .needsPermission)
    }

    func test_refresh_updatesState_whenPermissionChanges() {
        var isTrusted = false
        let gate = PermissionGate(checkIsTrusted: { isTrusted })
        let controller = AppPermissionStateController(gate: gate)
        XCTAssertEqual(controller.state, .needsPermission)

        isTrusted = true
        controller.refresh()

        XCTAssertEqual(controller.state, .ready)
    }
}
