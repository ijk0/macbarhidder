import AppKit
import SwiftUI

final class PermissionOnboardingViewModel: ObservableObject {
    private let openSettings: () -> Void

    init(openSettings: @escaping () -> Void) {
        self.openSettings = openSettings
    }

    func didTapGrantAccess() {
        openSettings()
    }
}

enum AccessibilitySettings {
    static let privacyAccessibilityURL = URL(
        string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
    )!

    static func open(openURL: (URL) -> Bool = { NSWorkspace.shared.open($0) }) {
        _ = openURL(privacyAccessibilityURL)
    }
}

struct PermissionOnboardingView: View {
    @ObservedObject var viewModel: PermissionOnboardingViewModel

    var body: some View {
        VStack(spacing: 12) {
            Text("Accessibility Access Required")
                .font(.headline)
            Button("Grant Access") {
                viewModel.didTapGrantAccess()
            }
        }
        .padding()
    }
}
