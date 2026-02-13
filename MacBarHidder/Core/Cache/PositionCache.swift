import CoreGraphics
import Foundation

final class PositionCache {
    private let defaults: UserDefaults
    private let key = "PositionCache.positions"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func save(itemID: String, position: CGPoint) {
        var dict = loadDict()
        dict[itemID] = [Double(position.x), Double(position.y)]
        defaults.set(dict, forKey: key)
    }

    func position(for itemID: String) -> CGPoint? {
        guard let pair = loadDict()[itemID], pair.count == 2 else { return nil }
        return CGPoint(x: pair[0], y: pair[1])
    }

    func removeAll() {
        defaults.removeObject(forKey: key)
    }

    private func loadDict() -> [String: [Double]] {
        defaults.dictionary(forKey: key) as? [String: [Double]] ?? [:]
    }
}
