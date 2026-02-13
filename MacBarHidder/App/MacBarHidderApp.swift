import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let toggleController = BarToggleController()
    private var separatorItem: SeparatorStatusItem?

    func applicationDidFinishLaunching(_ notification: Notification) {
        separatorItem = SeparatorStatusItem(toggleController: toggleController)
    }

    func applicationDidResignActive(_ notification: Notification) {
        toggleController.handleAppDidResignActive()
    }
}
