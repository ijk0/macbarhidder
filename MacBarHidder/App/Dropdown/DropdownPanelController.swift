import AppKit

@MainActor
final class DropdownPanelController {
    private var panel: NSPanel?
    private(set) var isShowing = false
    private var dismissTimer: DispatchWorkItem?
    private var clickMonitor: Any?
    private var keyMonitor: Any?

    func show(below buttonFrame: NSRect, on screen: NSScreen) {
        dismiss()

        let hiddenRect = hiddenMenuBarRect(screen: screen, chevronMinX: buttonFrame.minX)
        guard let image = captureMenuBarRegion(rect: hiddenRect) else { return }

        let panel = NSPanel(
            contentRect: NSRect(x: hiddenRect.minX, y: screen.frame.maxY - screen.frame.height + screen.visibleFrame.maxY - image.size.height - 4,
                                width: image.size.width, height: image.size.height),
            styleMask: [.nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.level = .popUpMenu
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = true

        let imageView = NSImageView(image: image)
        imageView.frame = NSRect(origin: .zero, size: image.size)
        panel.contentView = imageView

        panel.orderFront(nil)
        self.panel = panel
        isShowing = true

        clickMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] event in
            if let self, self.isShowing, event.window !== self.panel {
                self.dismiss()
            }
            return event
        }

        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            if event.keyCode == 53 { // Escape
                self?.dismiss()
                return nil
            }
            return event
        }

        let timer = DispatchWorkItem { [weak self] in self?.dismiss() }
        dismissTimer = timer
        DispatchQueue.main.asyncAfter(deadline: .now() + 5.0, execute: timer)
    }

    func dismiss() {
        panel?.orderOut(nil)
        panel = nil
        isShowing = false
        dismissTimer?.cancel()
        dismissTimer = nil
        if let clickMonitor { NSEvent.removeMonitor(clickMonitor) }
        clickMonitor = nil
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
        keyMonitor = nil
    }

    func handleClick(at pointInPanel: NSPoint, screen: NSScreen, chevronMinX: CGFloat) {
        let hiddenRect = hiddenMenuBarRect(screen: screen, chevronMinX: chevronMinX)
        let screenPoint = CGPoint(
            x: hiddenRect.minX + pointInPanel.x,
            y: screen.frame.maxY - screen.frame.height
        )

        dismiss()

        if let mouseDown = CGEvent(mouseEventSource: nil, mouseType: .leftMouseDown, mouseCursorPosition: screenPoint, mouseButton: .left) {
            mouseDown.post(tap: .cghidEventTap)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
            if let mouseUp = CGEvent(mouseEventSource: nil, mouseType: .leftMouseUp, mouseCursorPosition: screenPoint, mouseButton: .left) {
                mouseUp.post(tap: .cghidEventTap)
            }
        }
    }

    private func hiddenMenuBarRect(screen: NSScreen, chevronMinX: CGFloat) -> CGRect {
        let menuBarHeight: CGFloat = 24
        return CGRect(x: 0, y: 0, width: chevronMinX, height: menuBarHeight)
    }

    private func captureMenuBarRegion(rect: CGRect) -> NSImage? {
        guard let cgImage = CGWindowListCreateImage(
            rect,
            .optionOnScreenOnly,
            kCGNullWindowID,
            [.bestResolution]
        ) else { return nil }
        return NSImage(cgImage: cgImage, size: NSSize(width: rect.width, height: rect.height))
    }
}
