import ApplicationServices
import AppKit
import SwiftUI

@main
struct MacBarHidderApp: App {
    private let ruleStore = RuleStore(defaults: .standard)
    private let axClient = SystemAXMenuBarClient()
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
                            inventoryService: MenuBarInventoryService(client: axClient),
                            dragCoordinator: DragCoordinator(axClient: axClient, ruleStore: ruleStore)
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
