protocol InventoryRefreshing {
    func refresh()
}

final class StatusItemController {
    private let inventory: InventoryRefreshing

    init(inventory: InventoryRefreshing) {
        self.inventory = inventory
    }

    func didTapRefresh() {
        inventory.refresh()
    }
}
