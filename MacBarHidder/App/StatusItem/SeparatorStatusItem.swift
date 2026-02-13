import AppKit
import Combine

@MainActor
final class SeparatorStatusItem {
    private let statusItem: NSStatusItem
    private let toggleController: BarToggleController
    private var cancellable: AnyCancellable?

    init(toggleController: BarToggleController) {
        self.toggleController = toggleController
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        if let button = statusItem.button {
            button.title = "‹"
            button.action = #selector(handleClick)
            button.target = self
        }

        cancellable = toggleController.$isCollapsed
            .receive(on: DispatchQueue.main)
            .sink { [weak self] isCollapsed in
                self?.statusItem.button?.title = isCollapsed ? "‹" : "›"
            }
    }

    @objc private func handleClick() {
        toggleController.toggle()
    }
}
