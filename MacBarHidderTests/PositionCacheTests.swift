import XCTest
import CoreGraphics
@testable import MacBarHidder

final class PositionCacheTests: XCTestCase {
    func test_saveAndLoad_roundtripsPosition() {
        let defaults = UserDefaults(suiteName: "PositionCacheTests")!
        defaults.removePersistentDomain(forName: "PositionCacheTests")
        let cache = PositionCache(defaults: defaults)

        cache.save(itemID: "wifi-123", position: CGPoint(x: 800, y: 0))

        XCTAssertEqual(cache.position(for: "wifi-123"), CGPoint(x: 800, y: 0))
    }

    func test_position_returnsNil_forUnknownItem() {
        let defaults = UserDefaults(suiteName: "PositionCacheTests2")!
        defaults.removePersistentDomain(forName: "PositionCacheTests2")
        let cache = PositionCache(defaults: defaults)

        XCTAssertNil(cache.position(for: "unknown"))
    }

    func test_removeAll_clearsCache() {
        let defaults = UserDefaults(suiteName: "PositionCacheTests3")!
        defaults.removePersistentDomain(forName: "PositionCacheTests3")
        let cache = PositionCache(defaults: defaults)
        cache.save(itemID: "a", position: CGPoint(x: 100, y: 0))

        cache.removeAll()

        XCTAssertNil(cache.position(for: "a"))
    }
}
