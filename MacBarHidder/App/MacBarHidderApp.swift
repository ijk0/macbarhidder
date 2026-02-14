import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let ruleStore = RuleStore()
    lazy var toggleController = BarToggleController(ruleStore: ruleStore)
    private var separatorItem: SeparatorStatusItem?

    func applicationDidFinishLaunching(_ notification: Notification) {
        separatorItem = SeparatorStatusItem(toggleController: toggleController, ruleStore: ruleStore)
    }

    func applicationDidResignActive(_ notification: Notification) {
        toggleController.handleAppDidResignActive()
    }
}
