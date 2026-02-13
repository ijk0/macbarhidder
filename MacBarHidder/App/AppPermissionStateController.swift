import Combine
import Foundation

final class AppPermissionStateController: ObservableObject {
    @Published private(set) var state: PermissionState

    private let gate: PermissionGate
    private var debounceItem: DispatchWorkItem?
    private let debounceInterval: TimeInterval

    init(gate: PermissionGate, debounceInterval: TimeInterval = 0.5) {
        self.gate = gate
        self.debounceInterval = debounceInterval
        self.state = gate.state
    }

    func refresh() {
        debounceItem?.cancel()
        let item = DispatchWorkItem { [weak self] in
            guard let self else { return }
            self.state = self.gate.state
        }
        debounceItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + debounceInterval, execute: item)
    }
}
