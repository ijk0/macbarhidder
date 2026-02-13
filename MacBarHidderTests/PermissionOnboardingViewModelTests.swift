import XCTest
@testable import MacBarHidder

final class PermissionOnboardingViewModelTests: XCTestCase {
    func test_permissionCTA_requestsSystemSettings_whenNotTrusted() {
        var opened = false
        let vm = PermissionOnboardingViewModel(openSettings: { opened = true })

        vm.didTapGrantAccess()

        XCTAssertTrue(opened)
    }
}
