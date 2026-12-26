import AppKit
import MaestroCore
import WebKit

/// Shows one Janitor issue as it stands in the mail, between the shell and the Claude column: a bar with the number,
/// the project and a close button, and the HTML of the issue below it.
final class IssuePaneView: NSView, WKNavigationDelegate {
    private static let barHeight: CGFloat = 24

    private let title = NSTextField(labelWithString: "")
    private let closeButton: NSButton
    private let status = NSTextField(labelWithString: "Issue laden…")
    private let web: WKWebView

    /// The close button sends `closeIssuePane(_:)` to the target.
    init(issue: String, project: String, target: AnyObject) {
        let image = NSImage(systemSymbolName: "xmark", accessibilityDescription: "Sluit issue") ?? NSImage()
        closeButton = NSButton(image: image, target: target, action: #selector(MainWindowController.closeIssuePane(_:)))
        // The mail comes from outsiders: no script runs in it.
        let configuration = WKWebViewConfiguration()
        configuration.defaultWebpagePreferences.allowsContentJavaScript = false
        web = WKWebView(frame: .zero, configuration: configuration)
        super.init(frame: .zero)
        wantsLayer = true
        layer?.backgroundColor = NSColor.windowBackgroundColor.cgColor
        let text = NSMutableAttributedString(string: "Issue \(issue)", attributes: [.font: NSFont.boldSystemFont(ofSize: 12)])
        text.append(NSAttributedString(string: "  \(project)", attributes: [.font: NSFont.systemFont(ofSize: 12),
                                                                           .foregroundColor: NSColor.secondaryLabelColor]))
        title.attributedStringValue = text
        title.lineBreakMode = .byTruncatingTail
        closeButton.isBordered = false
        closeButton.refusesFirstResponder = true
        closeButton.toolTip = "Sluit issue"
        status.textColor = .secondaryLabelColor
        status.alignment = .center
        web.navigationDelegate = self
        web.isHidden = true
        [title, closeButton, web, status].forEach(addSubview)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    /// Shows the document of the issue, or that there is none.
    func show(html: String?) {
        status.stringValue = PhoneIssuePage.unreadableText
        status.isHidden = html != nil
        web.isHidden = html == nil
        if let html { web.loadHTMLString(html, baseURL: nil) }
    }

    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        let (bar, rest) = bounds.divided(atDistance: Self.barHeight, from: .maxYEdge)
        title.frame = NSRect(x: 8, y: bar.minY + 4, width: max(0, bar.width - 36), height: 16)
        closeButton.frame = NSRect(x: bar.maxX - 24, y: bar.minY + 3, width: 18, height: 18)
        web.frame = rest
        status.frame = NSRect(x: 0, y: rest.midY - 8, width: rest.width, height: 16)
    }

    /// The document itself loads in the view; a click on a link opens the default browser or mail app,
    /// and nothing else ever navigates.
    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction) async -> WKNavigationActionPolicy {
        guard let url = action.request.url, url.scheme != "about" else { return .allow }
        if action.navigationType == .linkActivated, ["http", "https", "mailto"].contains(url.scheme?.lowercased()) {
            NSWorkspace.shared.open(url)
        }
        return .cancel
    }
}
