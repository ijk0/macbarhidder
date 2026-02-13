import XCTest
@testable import MacBarHidder

@MainActor
final class MenuBarInventoryServiceTests: XCTestCase {
    func test_snapshot_filters_unmovable_items_whenRequested() {
        let client = MockAXMenuBarClient(items: [
            .init(id: "a", title: "A", owningAppBundleID: "app.a", isMovable: true, position: nil),
            .init(id: "b", title: "B", owningAppBundleID: "app.b", isMovable: false, position: nil)
        ])
        let service = MenuBarInventoryService(client: client)

        let movableOnly = service.snapshot(includeUnmovable: false)
        XCTAssertEqual(movableOnly.map(\.id), ["a"])
    }
}

@MainActor
private struct MockAXMenuBarClient: AXMenuBarClient {
    let items: [InventoryItem]

    func listItems() -> [InventoryItem] {
        items
    }
}
