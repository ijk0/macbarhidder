import ApplicationServices
import AppKit
import SwiftUI

@main
struct MacBarHidderApp: App {
    private let statusItemController = StatusItemController(inventory: NoopInventoryService())
    private let ruleStore = RuleStore(defaults: .standard)
    private let inventoryService = MenuBarInventoryService(client: SystemAXMenuBarClient())
    @StateObject private var permissionController: AppPermissionStateController

    init() {
        _permissionController = StateObject(
            wrappedValue: AppPermissionStateController(
                gate: PermissionGate(checkIsTrusted: { AXIsProcessTrusted() })
            )
        )
    }

    var body: some Scene {
        WindowGroup {
            Group {
                switch permissionController.state {
                case .needsPermission:
                    PermissionOnboardingView(
                        viewModel: PermissionOnboardingViewModel(openSettings: {
                            AccessibilitySettings.open()
                        })
                    )
                case .ready:
                    HiddenBarView(
                        viewModel: HiddenBarViewModel(
                            ruleStore: ruleStore,
                            inventoryService: inventoryService
                        )
                    )
                }
            }
            .onAppear {
                permissionController.refresh()
            }
            .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
                permissionController.refresh()
            }
        }
    }
}

private struct NoopInventoryService: InventoryRefreshing {
    func refresh() {}
}
