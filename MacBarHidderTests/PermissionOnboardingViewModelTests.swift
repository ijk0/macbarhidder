import XCTest
@testable import MacBarHidder

final class PermissionOnboardingViewModelTests: XCTestCase {
    func test_permissionCTA_requestsSystemSettings_whenNotTrusted() {
        var opened = false
        let vm = PermissionOnboardingViewModel(openSettings: { opened = true })

        vm.didTapGrantAccess()

        XCTAssertTrue(opened)
    }

    func test_accessibilitySettings_open_usesAccessibilityPrivacyURL() {
        var openedURL: URL?

        AccessibilitySettings.open { url in
            openedURL = url
            return true
        }

        XCTAssertEqual(
            openedURL?.absoluteString,
            "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
        )
    }
}
