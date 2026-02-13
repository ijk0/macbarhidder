import ApplicationServices
import AppKit

@MainActor
final class SystemAXMenuBarClient: AXMenuBarClient, DragAXClient {
    private let checkIsTrusted: () -> Bool

    init(checkIsTrusted: @escaping () -> Bool = { AXIsProcessTrusted() }) {
        self.checkIsTrusted = checkIsTrusted
    }

    func listItems() -> [InventoryItem] {
        guard checkIsTrusted() else {
            return []
        }

        guard
            let systemUIServer = NSRunningApplication.runningApplications(
                withBundleIdentifier: "com.apple.systemuiserver"
            ).first
        else {
            return []
        }

        let appElement = AXUIElementCreateApplication(systemUIServer.processIdentifier)
        guard let menuBar = copyElement(from: appElement, attribute: kAXMenuBarAttribute as CFString) else {
            return []
        }

        let children = copyElements(from: menuBar, attribute: kAXChildrenAttribute as CFString)
        return children.enumerated().map { index, item in
            let title = copyString(from: item, attribute: kAXTitleAttribute as CFString)
                ?? copyString(from: item, attribute: kAXDescriptionAttribute as CFString)
                ?? "Item \(index + 1)"
            let identifier = copyString(from: item, attribute: kAXIdentifierAttribute as CFString)
                ?? copyString(from: item, attribute: kAXHelpAttribute as CFString)
                ?? title
            let pid = "\(systemUIServer.processIdentifier)"
            let id = "\(identifier)-\(pid)"

            return InventoryItem(
                id: id,
                title: title,
                owningAppBundleID: nil,
                isMovable: isMovable(item)
            )
        }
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

    private func copyElement(from element: AXUIElement, attribute: CFString) -> AXUIElement? {
        var value: CFTypeRef?
        let error = AXUIElementCopyAttributeValue(element, attribute, &value)
        guard error == .success, let value else {
            return nil
        }
        guard CFGetTypeID(value) == AXUIElementGetTypeID() else {
            return nil
        }
        // value is a CFTypeRef confirmed to be AXUIElement by the type ID check above.
        // swiftlint:disable:next force_cast
        return (value as! AXUIElement)
    }

    private func copyElements(from element: AXUIElement, attribute: CFString) -> [AXUIElement] {
        var value: CFTypeRef?
        let error = AXUIElementCopyAttributeValue(element, attribute, &value)
        guard error == .success else {
            return []
        }
        return value as? [AXUIElement] ?? []
    }

    private func copyString(from element: AXUIElement, attribute: CFString) -> String? {
        var value: CFTypeRef?
        let error = AXUIElementCopyAttributeValue(element, attribute, &value)
        guard error == .success else {
            return nil
        }
        return value as? String
    }

    private func isMovable(_ element: AXUIElement) -> Bool {
        var settable = DarwinBoolean(false)
        let error = AXUIElementIsAttributeSettable(
            element,
            kAXPositionAttribute as CFString,
            &settable
        )
        guard error == .success else {
            return false
        }
        return settable.boolValue
    }
}

private extension DarwinBoolean {
    var boolValue: Bool {
        self == true
    }
}
