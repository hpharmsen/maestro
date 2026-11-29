import AppKit

/// Holds one terminal pane and draws its marks: a border for focus or a waiting Claude, a dim layer
/// when it has no focus, and the + and x buttons while the mouse is over it (KTD8).
final class PaneContainerView: NSView {
    private static let border: CGFloat = 2
    private static let focusColor = NSColor.controlAccentColor.withAlphaComponent(0.7)
    private static let waitingColor = NSColor.systemOrange

    let pane: TerminalPaneView
    private let dim = DimView()
    private let buttons = NSView()
    private let addButton: NSButton
    private let closeButton: NSButton
    private var isHovered = false { didSet { placeButtons() } }

    /// The buttons send `splitPane(_:)` and `closePane(_:)` to the target, which finds the pane through the sender.
    init(pane: TerminalPaneView, target: AnyObject) {
        self.pane = pane
        addButton = Self.button("plus", "Splits pane", #selector(MainWindowController.splitPane(_:)), target)
        closeButton = Self.button("xmark", "Sluit pane", #selector(MainWindowController.closePane(_:)), target)
        super.init(frame: .zero)
        wantsLayer = true
        layer?.backgroundColor = pane.nativeBackgroundColor.cgColor
        layer?.borderWidth = Self.border
        layer?.borderColor = NSColor.clear.cgColor
        // The pane's own background at low alpha dims both the dark shell and the light Claude theme.
        dim.wantsLayer = true
        dim.layer?.backgroundColor = pane.nativeBackgroundColor.withAlphaComponent(0.25).cgColor
        buttons.wantsLayer = true
        buttons.layer?.backgroundColor = NSColor.windowBackgroundColor.withAlphaComponent(0.9).cgColor
        buttons.layer?.cornerRadius = 4
        buttons.isHidden = true
        buttons.addSubview(addButton)
        buttons.addSubview(closeButton)
        [pane, dim, buttons].forEach(addSubview)
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeInKeyWindow, .inVisibleRect],
                                       owner: self))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    private static func button(_ symbol: String, _ label: String, _ action: Selector, _ target: AnyObject) -> NSButton {
        let image = NSImage(systemSymbolName: symbol, accessibilityDescription: label) ?? NSImage()
        let button = NSButton(image: image, target: target, action: action)
        button.isBordered = false
        button.refusesFirstResponder = true
        button.toolTip = label
        button.frame.size = NSSize(width: 18, height: 18)
        return button
    }

    /// Sets the marks: a focused pane gets the accent border and no dim, a waiting one without focus the waiting border.
    /// The x shows only when the pane may close, the + only when its column has room.
    func mark(focused: Bool, waiting: Bool, canAdd: Bool, canClose: Bool) {
        layer?.borderColor = (focused ? Self.focusColor : waiting ? Self.waitingColor : .clear).cgColor
        dim.isHidden = focused
        addButton.isHidden = !canAdd
        closeButton.isHidden = !canClose
        placeButtons()
    }

    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        pane.frame = bounds.insetBy(dx: Self.border, dy: Self.border)
        dim.frame = pane.frame
        placeButtons()
    }

    override func mouseEntered(with event: NSEvent) { isHovered = true }
    override func mouseExited(with event: NSEvent) { isHovered = false }

    /// Lines up the visible buttons in the top right corner, the + left of the x.
    private func placeButtons() {
        let shown = [addButton, closeButton].filter { !$0.isHidden }
        buttons.isHidden = !isHovered || shown.isEmpty
        for (index, button) in shown.enumerated() { button.setFrameOrigin(NSPoint(x: 2 + CGFloat(index) * 20, y: 2)) }
        let size = NSSize(width: CGFloat(shown.count) * 20 + 2, height: 22)
        buttons.frame = NSRect(x: bounds.maxX - size.width - 8, y: bounds.maxY - size.height - 8, width: size.width,
                               height: size.height)
    }
}

/// The dim layer lets every click and scroll through to the terminal below it.
private final class DimView: NSView {
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
}
