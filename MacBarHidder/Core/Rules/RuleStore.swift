import Foundation

final class RuleStore {
    let defaults: UserDefaults
    private let lock = NSLock()

    private enum Keys {
        static let hiddenIDs = "RuleStore.hiddenIDs"
        static let hiddenOrder = "RuleStore.hiddenOrder"
        static let autoCollapseDelay = "RuleStore.autoCollapseDelay"
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func setHidden(id: String, hidden: Bool) {
        lock.lock()
        defer { lock.unlock() }
        var ids = Set(defaults.stringArray(forKey: Keys.hiddenIDs) ?? [])
        if hidden {
            ids.insert(id)
        } else {
            ids.remove(id)
        }
        defaults.set(Array(ids), forKey: Keys.hiddenIDs)
    }

    func isHidden(_ id: String) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        let ids = Set(defaults.stringArray(forKey: Keys.hiddenIDs) ?? [])
        return ids.contains(id)
    }

    func setOrder(_ ids: [String]) {
        lock.lock()
        defer { lock.unlock() }
        defaults.set(ids, forKey: Keys.hiddenOrder)
    }

    func hiddenOrder() -> [String] {
        lock.lock()
        defer { lock.unlock() }
        return defaults.stringArray(forKey: Keys.hiddenOrder) ?? []
    }

    var autoCollapseDelay: TimeInterval {
        get {
            lock.lock()
            defer { lock.unlock() }
            let val = defaults.double(forKey: Keys.autoCollapseDelay)
            return val == 0 ? 3.0 : val
        }
        set {
            lock.lock()
            defer { lock.unlock() }
            defaults.set(newValue, forKey: Keys.autoCollapseDelay)
        }
    }
}
