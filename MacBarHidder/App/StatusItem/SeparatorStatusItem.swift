import AppKit
import Combine

@MainActor
final class SeparatorStatusItem: NSObject {
    private let toggleItem: NSStatusItem
    private let separatorItem: NSStatusItem
    private let toggleController: BarToggleController
    private var cancellable: AnyCancellable?

    private let expandedLength: CGFloat = 20
    private let collapsedLength: CGFloat = 10_000

    init(toggleController: BarToggleController) {
        self.toggleController = toggleController
        self.toggleItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        self.separatorItem = NSStatusBar.system.statusItem(withLength: 20)
        super.init()

        if let button = toggleItem.button {
            button.title = "<"
            button.target = self
            button.action = #selector(handleClick)
        }

        if let button = separatorItem.button {
            button.title = "|"
            button.appearsDisabled = true
        }

        // Delay collapse so macOS has time to position both items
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

    @objc private func handleClick() {
        toggleController.toggle()
    }
}
