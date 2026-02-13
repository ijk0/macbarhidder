import Combine

final class AppPermissionStateController: ObservableObject {
    @Published private(set) var state: PermissionState

    private let gate: PermissionGate

    init(gate: PermissionGate) {
        self.gate = gate
        self.state = gate.state
    }

    func refresh() {
        state = gate.state
    }
}
