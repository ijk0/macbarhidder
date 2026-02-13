import SwiftUI

@main
struct MacBarHidderApp: App {
    private let statusItemController = StatusItemController(inventory: NoopInventoryService())

    var body: some Scene {
        WindowGroup {
            PermissionOnboardingView(
                viewModel: PermissionOnboardingViewModel(openSettings: {})
            )
        }
    }
}

private struct NoopInventoryService: InventoryRefreshing {
    func refresh() {}
}
