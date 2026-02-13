import ApplicationServices
import AppKit

@MainActor
final class SystemAXMenuBarClient: AXMenuBarClient, DragAXClient {
    private let checkIsTrusted: () -> Bool
    private let positionCache = PositionCache()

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
            let position = copyPoint(from: item, attribute: kAXPositionAttribute as CFString)

            return InventoryItem(
                id: id,
                title: title,
                owningAppBundleID: nil,
                isMovable: isMovable(item),
                position: position
            )
        }
    }

    func moveToHiddenBar(itemID: String) -> DragResult {
        guard checkIsTrusted() else { return .permissionDenied }
        guard let element = findElement(byID: itemID) else {
            return .failed("Item not found")
        }
        if let pos = copyPoint(from: element, attribute: kAXPositionAttribute as CFString) {
            positionCache.save(itemID: itemID, position: pos)
        }
        return setPosition(of: element, to: CGPoint(x: -200, y: 0))
    }

    func moveToMainBar(itemID: String) -> DragResult {
        guard checkIsTrusted() else { return .permissionDenied }
        guard let element = findElement(byID: itemID) else {
            return .failed("Item not found")
        }
        guard let savedPos = positionCache.position(for: itemID) else {
            return .failed("No saved position for item")
        }
        return setPosition(of: element, to: savedPos)
    }

    // MARK: - AX Helpers

    private func findElement(byID itemID: String) -> AXUIElement? {
        guard let systemUIServer = NSRunningApplication.runningApplications(
            withBundleIdentifier: "com.apple.systemuiserver"
        ).first else { return nil }

        let appElement = AXUIElementCreateApplication(systemUIServer.processIdentifier)
        guard let menuBar = copyElement(from: appElement, attribute: kAXMenuBarAttribute as CFString) else {
            return nil
        }

        let children = copyElements(from: menuBar, attribute: kAXChildrenAttribute as CFString)
        let pid = "\(systemUIServer.processIdentifier)"
        return children.enumerated().first { index, item in
            let identifier = copyString(from: item, attribute: kAXIdentifierAttribute as CFString)
                ?? copyString(from: item, attribute: kAXHelpAttribute as CFString)
                ?? (copyString(from: item, attribute: kAXTitleAttribute as CFString)
                    ?? copyString(from: item, attribute: kAXDescriptionAttribute as CFString)
                    ?? "Item \(index + 1)")
            return "\(identifier)-\(pid)" == itemID
        }?.1
    }

    private func setPosition(of element: AXUIElement, to point: CGPoint) -> DragResult {
        var mutablePoint = point
        guard let axValue = AXValueCreate(.cgPoint, &mutablePoint) else {
            return .failed("Failed to create AXValue")
        }
        let error = AXUIElementSetAttributeValue(element, kAXPositionAttribute as CFString, axValue)
        guard error == .success else {
            return .failed("AX position set failed: \(error.rawValue)")
        }
        return .success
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

    private func copyPoint(from element: AXUIElement, attribute: CFString) -> CGPoint? {
        var value: CFTypeRef?
        let error = AXUIElementCopyAttributeValue(element, attribute, &value)
        guard error == .success, let value else { return nil }
        var point = CGPoint.zero
        // swiftlint:disable:next force_cast
        guard AXValueGetValue(value as! AXValue, .cgPoint, &point) else { return nil }
        return point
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
