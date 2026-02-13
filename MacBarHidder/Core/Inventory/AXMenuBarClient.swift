import CoreGraphics

struct InventoryItem: Hashable {
    let id: String
    let title: String
    let owningAppBundleID: String?
    let isMovable: Bool
    let position: CGPoint?
}

@MainActor
protocol AXMenuBarClient {
    func listItems() -> [InventoryItem]
}
