import ApplicationServices

final class SystemAXMenuBarClient: AXMenuBarClient, DragAXClient {
    private let checkIsTrusted: () -> Bool

    init(checkIsTrusted: @escaping () -> Bool = { AXIsProcessTrusted() }) {
        self.checkIsTrusted = checkIsTrusted
    }

    func listItems() -> [InventoryItem] {
        []
    }

    func moveToHiddenBar(itemID: String) -> DragResult {
        guard checkIsTrusted() else {
            return .permissionDenied
        }
        return .failed("AX move to hidden bar not implemented")
    }

    func moveToMainBar(itemID: String) -> DragResult {
        guard checkIsTrusted() else {
            return .permissionDenied
        }
        return .failed("AX move to main bar not implemented")
    }
}
