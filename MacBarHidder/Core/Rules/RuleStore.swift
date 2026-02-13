import Foundation

final class RuleStore {
    let defaults: UserDefaults

    private enum Keys {
        static let hiddenIDs = "RuleStore.hiddenIDs"
        static let hiddenOrder = "RuleStore.hiddenOrder"
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func setHidden(id: String, hidden: Bool) {
        var ids = Set(defaults.stringArray(forKey: Keys.hiddenIDs) ?? [])
        if hidden {
            ids.insert(id)
        } else {
            ids.remove(id)
        }
        defaults.set(Array(ids), forKey: Keys.hiddenIDs)
    }

    func isHidden(_ id: String) -> Bool {
        let ids = Set(defaults.stringArray(forKey: Keys.hiddenIDs) ?? [])
        return ids.contains(id)
    }

    func setOrder(_ ids: [String]) {
        defaults.set(ids, forKey: Keys.hiddenOrder)
    }

    func hiddenOrder() -> [String] {
        defaults.stringArray(forKey: Keys.hiddenOrder) ?? []
    }
}
