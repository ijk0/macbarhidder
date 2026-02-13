final class MenuBarInventoryService {
    private let client: AXMenuBarClient

    init(client: AXMenuBarClient) {
        self.client = client
    }

    func snapshot(includeUnmovable: Bool) -> [InventoryItem] {
        let items = client.listItems()
        guard !includeUnmovable else {
            return items
        }
        return items.filter(\.isMovable)
    }
}
