import Foundation

@MainActor
final class BarToggleController: ObservableObject {
    @Published private(set) var isCollapsed = true

    private let dragCoordinator: DragCoordinator
    private let ruleStore: HiddenRuleStore
    private let autoCollapseDelay: TimeInterval
    private var collapseTimer: DispatchWorkItem?

    init(
        dragCoordinator: DragCoordinator,
        ruleStore: HiddenRuleStore,
        autoCollapseDelay: TimeInterval = 3.0
    ) {
        self.dragCoordinator = dragCoordinator
        self.ruleStore = ruleStore
        self.autoCollapseDelay = autoCollapseDelay
    }

    func toggle() {
        if isCollapsed {
            expand()
        } else {
            collapse()
        }
    }

    func collapse() {
        cancelTimer()
        let hiddenIDs = ruleStore.hiddenOrder()
        for id in hiddenIDs {
            _ = dragCoordinator.hide(itemID: id)
        }
        isCollapsed = true
    }

    func handleAppDidResignActive() {
        guard !isCollapsed else { return }
        collapse()
    }

    private func expand() {
        let hiddenIDs = ruleStore.hiddenOrder()
        for id in hiddenIDs {
            _ = dragCoordinator.unhide(itemID: id)
        }
        isCollapsed = false
        scheduleAutoCollapse()
    }

    private func scheduleAutoCollapse() {
        cancelTimer()
        guard autoCollapseDelay > 0 else { return }
        let item = DispatchWorkItem { [weak self] in
            self?.collapse()
        }
        collapseTimer = item
        DispatchQueue.main.asyncAfter(deadline: .now() + autoCollapseDelay, execute: item)
    }

    private func cancelTimer() {
        collapseTimer?.cancel()
        collapseTimer = nil
    }
}
