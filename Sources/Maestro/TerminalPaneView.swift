import AppKit
import MaestroCore
import SwiftTerm

/// One terminal pane: a shell or a Claude session in a project folder.
final class TerminalPaneView: LocalProcessTerminalView {
    private(set) var spec: LaunchSpec
    private(set) var startedAt = Date.distantPast
    /// Set while the process is gone; Enter in this pane then calls it to start a new one.
    var onRestart: (() -> Void)? {
        didSet {
            if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
            keyMonitor = onRestart.flatMap { restart in
                // SwiftTerm sends keys straight to the process, so a dead pane needs its own listener.
                NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
                    let isEnter = event.keyCode == 36 || event.keyCode == 76
                    guard isEnter, let self, window?.firstResponder === self else { return event }
                    restart()
                    return nil
                }
            }
        }
    }
    private var keyMonitor: Any?
    /// True once the shell reports its directory (OSC 7); SwiftTerm then resolves relative links itself.
    var reportsDirectory = false
    /// The shell of the same project; a clicked script lands on its prompt.
    weak var shellPane: TerminalPaneView?
    /// Called when the pane gains or loses the focus.
    var onFocusChange: (() -> Void)?

    // SwiftTerm's becomeFirstResponder and resignFirstResponder cannot be overridden; both set hasFocus.
    override var hasFocus: Bool {
        get { super.hasFocus }
        set {
            super.hasFocus = newValue
            onFocusChange?()
        }
    }

    init(spec: LaunchSpec) {
        self.spec = spec
        super.init(frame: NSRect(x: 0, y: 0, width: 800, height: 600))
        TerminalTheme.apply(to: self, kind: spec.kind)
        // A plain click opens a link, as in WezTerm.
        linkHighlightMode = .hover
        // Option composes characters as elsewhere on the Mac (Option+E, E gives é);
        // it stays Meta on keys without text, so Option+Left and Option+Enter keep working.
        optionAsMetaKey = false
        optionAsMetaKeyForFunctionalKeys = true
        // SwiftTerm takes no drops; a dropped file pastes its path, as in Terminal.app.
        registerForDraggedTypes([.fileURL])
        _ = Self.repeatMonitor
    }

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation { .copy }

    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        let urls = sender.draggingPasteboard.readObjects(forClasses: [NSURL.self],
                                                         options: [.urlReadingFileURLsOnly: true]) as? [URL] ?? []
        guard !urls.isEmpty else { return false }
        pasteText(DroppedFiles.pasteText(urls.map(\.path)))
        window?.makeFirstResponder(self)
        return true
    }

    /// SwiftTerm has no context menu; a right click offers to copy the selection.
    override func menu(for event: NSEvent) -> NSMenu? {
        let menu = NSMenu()
        menu.addItem(withTitle: "Kopiëren", action: #selector(copy(_:)), keyEquivalent: "")
        return menu
    }

    // Claude Code takes the mouse, so a drag selected nothing and its release opened the link under it.
    // In a Claude pane the buttons select, open links and show the menu; the wheel still scrolls Claude Code.
    override func mouseDown(with event: NSEvent) { buttonsLocal { super.mouseDown(with: event) } }
    override func mouseDragged(with event: NSEvent) { buttonsLocal { super.mouseDragged(with: event) } }
    override func mouseUp(with event: NSEvent) { buttonsLocal { super.mouseUp(with: event) } }
    override func rightMouseDown(with event: NSEvent) { buttonsLocal { super.rightMouseDown(with: event) } }
    override func rightMouseUp(with event: NSEvent) { buttonsLocal { super.rightMouseUp(with: event) } }

    /// A held letter repeats, as in WezTerm: the repeat skips the input system, which would show the accent menu.
    /// SwiftTerm's keyDown is not open, so one monitor catches the repeats for the pane with the focus.
    private static let repeatMonitor: Any? = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
        guard event.isARepeat, let pane = event.window?.firstResponder as? TerminalPaneView, !pane.hasMarkedText(),
              event.modifierFlags.isDisjoint(with: [.command, .control]),
              let text = event.characters, let first = text.unicodeScalars.first,
              first.value >= 0x20, first.value != 0x7F, !(0xF700...0xF8FF).contains(first.value) else { return event }
        pane.insertText(text, replacementRange: NSRange(location: NSNotFound, length: 0))
        return nil
    }

    private func buttonsLocal(_ body: () -> Void) {
        guard spec.kind == .claude else { return body() }
        allowMouseReporting = false
        defer { allowMouseReporting = true }
        body()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    /// Claude prints paths relative to the project folder and reports no directory (OSC 7),
    /// so SwiftTerm would look for them in the folder of the app.
    /// A slash command is no file: it goes to the prompt, without Enter, so it can still be edited.
    /// SwiftTerm refuses to open a file that can run; it goes to the prompt of the shell instead.
    override func requestOpenLink(source: TerminalView, request: TerminalLinkRequest) {
        // A double or triple click selects the link and SwiftTerm then opens it too; selecting only selects.
        // A plain click clears the selection first, so it still opens the link.
        guard !selectionActive else { return }
        if !request.isExplicit, let command = spec.slashCommand(request.link) { return send(txt: command) }
        if !request.isExplicit, let shellPane, let command = spec.executableCommand(request.link) {
            return shellPane.prefill(command)
        }
        let isRelativeToPane = !request.isExplicit && !reportsDirectory
        request.openDefault(isRelativeToPane ? spec.resolvedLink(request.link) : nil)
    }

    /// Puts text on the prompt, without Enter, and takes the focus unless `takeFocus` is false. It goes in as a
    /// paste, bracketed where the program asked for that: Claude dropped a typed line feed, a pasted one stays.
    /// An empty text pastes nothing. With `clearingFirst` the prompt is emptied and the paste follows a moment later.
    func prefill(_ text: String, takeFocus: Bool = true, clearingFirst: Bool = false) {
        if takeFocus { window?.makeFirstResponder(self) }
        guard !text.isEmpty else { return }
        guard clearingFirst else { return pasteText(text) }
        send(txt: JanitorIssue.clearPrompt)
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.keyStep) { [weak self] in self?.pasteText(text) }
    }

    /// The wait between keys and a paste that Claude Code must not take as one input.
    private static let keyStep = 0.1

    /// Sends Enter after a prefill, unless `stop` returns true right before it. Claude Code takes an Enter that
    /// arrives together with a paste as part of the paste and leaves the text on the prompt, so the Enter
    /// follows a moment later.
    func submit(unless stop: (@MainActor () -> Bool)? = nil) {
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.keyStep) { [weak self] in
            guard let self, stop?() != true else { return }
            send(txt: "\r")
        }
    }

    /// Starts the process of the spec; a new spec restarts the pane under a new pane id.
    func start(_ newSpec: LaunchSpec? = nil) {
        if let newSpec { spec = newSpec }
        onRestart = nil
        reportsDirectory = false
        startedAt = Date()
        Self.keepSocketsFromChildren()
        startProcess(executable: spec.executable, args: spec.args, environment: spec.environment,
                     currentDirectory: spec.directory)
    }

    /// forkpty hands every open descriptor to the child, so a session would hold the phone server's port and a
    /// restarted Maestro could not bind it; close-on-exec keeps Maestro's sockets out of every session.
    private static func keepSocketsFromChildren() {
        var info = stat()
        for descriptor in 3..<getdtablesize() where fstat(descriptor, &info) == 0 && info.st_mode & S_IFMT == S_IFSOCK {
            _ = fcntl(descriptor, F_SETFD, fcntl(descriptor, F_GETFD) | FD_CLOEXEC)
        }
    }
}
