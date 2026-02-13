import SwiftUI

@main
struct MacBarHidderApp: App {
    var body: some Scene {
        WindowGroup {
            PermissionOnboardingView(
                viewModel: PermissionOnboardingViewModel(openSettings: {})
            )
        }
    }
}
