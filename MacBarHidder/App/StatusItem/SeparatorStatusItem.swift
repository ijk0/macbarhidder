import AppKit
import Combine

@MainActor
final class SeparatorStatusItem: NSObject {
    private let toggleItem: NSStatusItem
    private let separatorItem: NSStatusItem
    private let toggleController: BarToggleController
    private let dropdownController: DropdownPanelController
    private let settingsController: SettingsWindowController
    private var cancellable: AnyCancellable?

    private let expandedLength: CGFloat = 20
    private let collapsedLength: CGFloat = 10_000

    init(toggleController: BarToggleController, ruleStore: RuleStore) {
        self.toggleController = toggleController
        self.dropdownController = DropdownPanelController()
        self.settingsController = SettingsWindowController(ruleStore: ruleStore)
        self.toggleItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        self.separatorItem = NSStatusBar.system.statusItem(withLength: 20)
        super.init()

        if let button = toggleItem.button {
            button.title = "<"
            button.target = self
            button.action = #selector(handleClick(_:))
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }

        if let button = separatorItem.button {
            button.title = "|"
            button.appearsDisabled = true
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            self?.applyState()
            self?.startObserving()
        }
    }

    private func startObserving() {
        cancellable = toggleController.$isCollapsed
            .dropFirst()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.applyState()
            }
    }

    private func applyState() {
        let collapsed = toggleController.isCollapsed
        toggleItem.button?.title = collapsed ? "<" : ">"
        separatorItem.length = collapsed ? collapsedLength : expandedLength
    }

    @objc private func handleClick(_ sender: NSStatusBarButton) {
        guard let event = NSApp.currentEvent else { return }

        if event.type == .rightMouseUp {
            settingsController.showSettings()
        } else {
            if toggleController.isCollapsed {
                if let button = toggleItem.button, let screen = NSScreen.main {
                    let buttonFrame = button.window?.frame ?? .zero
                    dropdownController.show(below: buttonFrame, on: screen)
                }
            } else {
                dropdownController.dismiss()
                toggleController.collapse()
            }
        }
    }
}
