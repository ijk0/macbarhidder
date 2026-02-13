import XCTest
@testable import MacBarHidder

final class PermissionGateTests: XCTestCase {
    func test_initialState_isNeedsPermission_whenAccessibilityDenied() {
        let gate = PermissionGate(checkIsTrusted: { false })
        XCTAssertEqual(gate.state, .needsPermission)
    }
}
