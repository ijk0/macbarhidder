enum PermissionState {
    case needsPermission
    case ready
}

final class PermissionGate {
    private let checkIsTrusted: () -> Bool

    init(checkIsTrusted: @escaping () -> Bool) {
        self.checkIsTrusted = checkIsTrusted
    }

    var state: PermissionState {
        checkIsTrusted() ? .ready : .needsPermission
    }
}
