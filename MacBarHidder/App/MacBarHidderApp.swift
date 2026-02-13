import ApplicationServices
import AppKit
import SwiftUI

@MainActor
final class AppController: ObservableObject {
    let ruleStore = RuleStore(defaults: .standard)
    let axClient = SystemAXMenuBarClient()
    lazy var inventoryService = MenuBarInventoryService(client: axClient)
    lazy var dragCoordinator = DragCoordinator(axClient: axClient, ruleStore: ruleStore)
    lazy var toggleController = BarToggleController(
        dragCoordinator: dragCoordinator,
        ruleStore: ruleStore
    )
    let permissionController: AppPermissionStateController
    private var separatorItem: SeparatorStatusItem?

    init() {
        self.permissionController = AppPermissionStateController(
            gate: PermissionGate(checkIsTrusted: { AXIsProcessTrusted() })
        )
    }

    func setupSeparator() {
        guard separatorItem == nil else { return }
        separatorItem = SeparatorStatusItem(toggleController: toggleController)
    }
}

@main
struct MacBarHidderApp: App {
    @StateObject private var controller = AppController()

    var body: some Scene {
        WindowGroup {
            Group {
                switch controller.permissionController.state {
                case .needsPermission:
                    PermissionOnboardingView(
                        viewModel: PermissionOnboardingViewModel(openSettings: {
                            AccessibilitySettings.open()
                        })
                    )
                case .ready:
                    HiddenBarView(
                        viewModel: HiddenBarViewModel(
                            ruleStore: controller.ruleStore,
                            inventoryService: controller.inventoryService,
                            dragCoordinator: controller.dragCoordinator
                        )
                    )
                    .onAppear {
                        controller.setupSeparator()
                    }
                }
            }
            .onAppear {
                controller.permissionController.refresh()
            }
            .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
                controller.permissionController.refresh()
            }
            .onReceive(NotificationCenter.default.publisher(for: NSApplication.didResignActiveNotification)) { _ in
                controller.toggleController.handleAppDidResignActive()
            }
        }
    }
}
