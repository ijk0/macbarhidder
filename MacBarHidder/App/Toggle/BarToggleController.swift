import Foundation

@MainActor
final class BarToggleController: ObservableObject {
    @Published private(set) var isCollapsed = true

    private let ruleStore: RuleStore?
    private let fixedDelay: TimeInterval?
    private var collapseTimer: DispatchWorkItem?

    private var autoCollapseDelay: TimeInterval {
        if let fixed = fixedDelay { return fixed }
        return ruleStore?.autoCollapseDelay ?? 3.0
    }

    init(autoCollapseDelay: TimeInterval = 3.0) {
        self.fixedDelay = autoCollapseDelay
        self.ruleStore = nil
    }

    init(ruleStore: RuleStore) {
        self.ruleStore = ruleStore
        self.fixedDelay = nil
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
        isCollapsed = true
    }

    func handleAppDidResignActive() {
        guard !isCollapsed else { return }
        collapse()
    }

    private func expand() {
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
