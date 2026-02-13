enum DragResult: Equatable {
    case success
    case itemNotMovable
    case permissionDenied
    case failed(String)
}

protocol DragAXClient {
    func listItems() -> [InventoryItem]
    func moveToHiddenBar(itemID: String) -> DragResult
    func moveToMainBar(itemID: String) -> DragResult
}

protocol HiddenRuleStore: AnyObject {
    func setHidden(id: String, hidden: Bool)
    func isHidden(_ id: String) -> Bool
    func setOrder(_ ids: [String])
    func hiddenOrder() -> [String]
}

extension RuleStore: HiddenRuleStore {}

final class DragCoordinator {
    private let axClient: DragAXClient
    private let ruleStore: HiddenRuleStore

    init(axClient: DragAXClient, ruleStore: HiddenRuleStore) {
        self.axClient = axClient
        self.ruleStore = ruleStore
    }

    func hide(itemID: String) -> DragResult {
        guard let item = axClient.listItems().first(where: { $0.id == itemID }), item.isMovable else {
            return .itemNotMovable
        }

        let wasHidden = ruleStore.isHidden(itemID)
        ruleStore.setHidden(id: itemID, hidden: true)

        let moveResult = axClient.moveToHiddenBar(itemID: itemID)
        guard moveResult == .success else {
            ruleStore.setHidden(id: itemID, hidden: wasHidden)
            return moveResult
        }

        return .success
    }

    func unhide(itemID: String) -> DragResult {
        let moveResult = axClient.moveToMainBar(itemID: itemID)
        guard moveResult == .success else {
            return moveResult
        }

        ruleStore.setHidden(id: itemID, hidden: false)
        return .success
    }

    func reorderHidden(ids: [String]) {
        ruleStore.setOrder(ids)
    }
}
