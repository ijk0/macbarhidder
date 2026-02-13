struct InventoryItem: Hashable {
    let id: String
    let title: String
    let owningAppBundleID: String?
    let isMovable: Bool
}

protocol AXMenuBarClient {
    func listItems() -> [InventoryItem]
}
