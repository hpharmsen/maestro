import AppKit
import MaestroCore
import SwiftUI
import UniformTypeIdentifiers

/// The window: tiles bar on top, the project strip below it, then the two columns of panes of the selected project.
/// Also handles every user action.
final class MainWindowController: NSWindowController, NSSplitViewDelegate {
    private static let autosaveName = "MainWindow"
    private static let minPaneHeight: CGFloat = 80
    /// The width an issue pane gets when it is placed: the mail is at most 640 points wide, plus its margins.
    private static let issueWidth: CGFloat = 680

    private let store: ProjectStore
    private let tracker: AttentionTracker
    private let sessions: SessionManager
    private let icons: IconStore
    private let info: ProjectInfoStore
    private let commandKey = CommandKeyState()
    private let janitor: JanitorState
    private let commands: CommandBarState
    /// The Janitor page, over the place of the strip and the columns while it is in view (KTD7).
    private var janitorPage = NSView()
    /// The outer split with the shell column and the Claude column; each column is a split of its panes (KTD7).
    private let splitView = NSSplitView()
    private let columns = [NSSplitView(), NSSplitView()]
    private static let kinds = [PaneKind.shell, .claude]
    /// Per project the slot that last had the focus, in memory only (KTD11).
    private var lastFocus: [Project.ID: PaneRef] = [:]
    /// Per project the index of the Claude pane that last had the focus; a click in a shell leaves it.
    private var lastClaude: [Project.ID: Int] = [:]
    /// Per project the issue pane between its two columns, in memory only; it is no slot of the layout.
    private var issuePanes: [Project.ID: IssuePaneView] = [:]
    private let hint = NSTextField(labelWithString: "Kies een project in de balk, of zoek er een met Cmd+P.")
    private var strip = NSView()
    /// The split starts below the strip or below the bar; exactly one of the two is active (KTD1).
    private var splitBelowStrip = NSLayoutConstraint()
    private var splitBelowBar = NSLayoutConstraint()
    /// The loop that keeps the selected project fresh: git state and workflow step with an open strip,
    /// the git state alone with a closed one (KTD9).
    private var loop: Task<Void, Never>?
    /// The round that fetches the git state of every project in the bar, every minute, also in the background.
    private var barRound: Task<Void, Never>?
    /// The projects whose 'Afsluiten' runs; no other action may touch their panes meanwhile (KTD15).
    private(set) var closing: Set<Project.ID> = []

    /// What a click on an issue did: the bottom Claude pane that gets the command, or why nothing opened.
    enum IssueOpening { case opened(PaneRef), busy, unknown(String), folderGone }

    init(store: ProjectStore, tracker: AttentionTracker, sessions: SessionManager, icons: IconStore,
         info: ProjectInfoStore, janitor: JanitorState, commands: CommandBarState) {
        self.janitor = janitor
        self.commands = commands
        self.store = store
        self.tracker = tracker
        self.sessions = sessions
        self.icons = icons
        self.info = info
        let window = NSWindow(
            contentRect: .zero,
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "Maestro"
        window.minSize = NSSize(width: 480, height: 240)
        window.appearance = NSAppearance(named: .aqua)
        window.backgroundColor = TerminalTheme.background
        super.init(window: window)
        // Without a saved frame: 3/4 of the visible screen, centered (R1).
        if !window.setFrameUsingName(Self.autosaveName), let screen = NSScreen.main {
            window.setFrame(startFrame(in: screen.visibleFrame), display: false)
        }
        window.setFrameAutosaveName(Self.autosaveName)
        buildLayout(in: window)
        trackCommandKey()
        sessions.onPanesChanged = { [weak self] id, focus in
            guard let self else { return }
            remember(focus.flatMap(sessions.locate)?.ref, for: id)
            if store.selectedID == id { refresh(focus: focus) }
        }
        refresh()
        barRound = Task { [info] in
            while !Task.isCancelled {
                await info.pollBar()
                try? await Task.sleep(for: .seconds(60))
            }
        }
        // The project that was in view at the last quit or restart starts again and is shown.
        if let id = store.lastShownID { select(id) }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    private func buildLayout(in window: NSWindow) {
        // Passive, so the strip button in the bar leaves the typing in the terminal pane.
        let bar = PassiveHostingView(rootView: TilesBarView(store: store, tracker: tracker, icons: icons, info: info,
                                                             commandKey: commandKey, janitor: janitor,
                                                             actions: self))
        let strip = PassiveHostingView(rootView: ProjectStripView(store: store, info: info, janitor: janitor,
                                                                   actions: self))
        // The height is fixed by a constraint; the content must not add size constraints of its own.
        strip.sizingOptions = []
        self.strip = strip
        let janitorPage = PassiveHostingView(rootView: JanitorPageView(state: janitor, actions: self))
        janitorPage.sizingOptions = []
        self.janitorPage = janitorPage
        splitView.isVertical = true
        splitView.dividerStyle = .thin
        splitView.delegate = self
        for column in columns {
            column.isVertical = false
            column.dividerStyle = .thin
            column.delegate = self
        }
        let commandBar = PassiveHostingView(rootView: CommandBarView(state: commands, actions: self))
        commandBar.sizingOptions = []
        splitView.addArrangedSubview(columns[0])
        splitView.addArrangedSubview(ClaudeColumnView(column: columns[1], bar: commandBar))
        hint.textColor = .secondaryLabelColor
        guard let content = window.contentView else { return }
        for view in [bar, strip, splitView, hint, janitorPage] {
            view.translatesAutoresizingMaskIntoConstraints = false
            content.addSubview(view)
        }
        NSLayoutConstraint.activate([
            bar.topAnchor.constraint(equalTo: content.topAnchor),
            bar.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            bar.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            bar.heightAnchor.constraint(equalToConstant: TilesBarView.height),
            strip.topAnchor.constraint(equalTo: bar.bottomAnchor),
            strip.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            strip.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            strip.heightAnchor.constraint(equalToConstant: ProjectStripView.height),
            splitView.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            splitView.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            splitView.bottomAnchor.constraint(equalTo: content.bottomAnchor),
            hint.centerXAnchor.constraint(equalTo: splitView.centerXAnchor),
            hint.centerYAnchor.constraint(equalTo: splitView.centerYAnchor),
            janitorPage.topAnchor.constraint(equalTo: bar.bottomAnchor),
            janitorPage.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            janitorPage.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            janitorPage.bottomAnchor.constraint(equalTo: content.bottomAnchor),
        ])
        splitBelowStrip = splitView.topAnchor.constraint(equalTo: strip.bottomAnchor)
        splitBelowBar = splitView.topAnchor.constraint(equalTo: bar.bottomAnchor)
        placeStrip()
    }

    /// The share of the width the shell pane takes, per project; without a saved one the shell gets 1/3 (R3).
    private static func dividerKey(_ id: Project.ID) -> String { "divider.\(id.uuidString)" }

    private func dividerFraction(of id: Project.ID) -> CGFloat {
        let saved = UserDefaults.standard.double(forKey: Self.dividerKey(id))
        return saved > 0 ? saved : 1.0 / 3
    }

    /// Saves a divider of the selected project, only when HP drags it; AppKit names the divider
    /// on layout passes too, and at launch those left a pane 0 px wide. The outer divider goes to the user
    /// defaults, the dividers of a column to its shares in the layout (KTD7).
    func splitViewDidResizeSubviews(_ notification: Notification) {
        guard NSApp.currentEvent?.type == .leftMouseDragged, let id = store.selectedID,
              let split = notification.object as? NSSplitView else { return }
        if split === splitView {
            guard splitView.bounds.width > 0 else { return }
            UserDefaults.standard.set(columns[0].frame.width / splitView.bounds.width, forKey: Self.dividerKey(id))
        } else if let index = columns.firstIndex(of: split) {
            var layout = sessions.layout(of: id)
            let heights = split.arrangedSubviews.map { Double($0.frame.height) }
            let total = heights.reduce(0, +)
            // Resizing the window or dragging the outer divider keeps the shares up to pixel rounding;
            // only a pane that moved a point or more is a divider HP drags.
            guard zip(heights, layout.slots(Self.kinds[index])).contains(where: { abs($0 - $1.share * total) >= 1 }),
                  layout.setShares(heights, in: Self.kinds[index]) else { return }
            store.setPanes(layout, for: id)
        }
    }

    /// A pane in a column keeps a minimum height while HP drags a divider; the outer split is free as before.
    func splitView(_ split: NSSplitView, constrainMinCoordinate proposed: CGFloat, ofSubviewAt index: Int) -> CGFloat {
        split === splitView ? proposed : proposed + Self.minPaneHeight
    }

    func splitView(_ split: NSSplitView, constrainMaxCoordinate proposed: CGFloat, ofSubviewAt index: Int) -> CGFloat {
        split === splitView ? proposed : proposed - Self.minPaneHeight
    }

    /// Follows Cmd with a local monitor, which also sees the key when a terminal pane has the focus (KTD14).
    private func trackCommandKey() {
        NSEvent.addLocalMonitorForEvents(matching: .flagsChanged) { [commandKey] event in
            commandKey.isDown = event.modifierFlags.contains(.command)
            return event
        }
        // Cmd+Tab releases the key in another app, so no event tells us.
        NotificationCenter.default.addObserver(self, selector: #selector(commandKeyReleased),
                                               name: NSApplication.didResignActiveNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(appCameToFront),
                                               name: NSApplication.didBecomeActiveNotification, object: nil)
    }

    @objc private func commandKeyReleased(_ notification: Notification) { commandKey.isDown = false }

    @objc private func appCameToFront(_ notification: Notification) { restartLoop() }

    /// Shows or hides the strip and gives the split its place, in one layout pass without animation (KTD4).
    /// Never touches the focus or the attention tracker, unlike `refresh` and `show` (KTD5).
    private func placeStrip() {
        let isOpen = info.isOpen
        strip.isHidden = !isOpen
        // Off before on: both at once would conflict.
        (isOpen ? splitBelowBar : splitBelowStrip).isActive = false
        (isOpen ? splitBelowStrip : splitBelowBar).isActive = true
        window?.contentView?.layoutSubtreeIfNeeded()
    }

    /// Starts the loop again with a round right away, then one every five seconds. With an open strip the first
    /// round fetches everything of the project and the later ones its git state and workflow step; with a closed
    /// strip every round fetches the git state alone. It ends by itself without selection or in the background.
    private func restartLoop() {
        loop?.cancel()
        loop = Task { [store, info] in
            var isFirstRound = true
            while !Task.isCancelled, let id = store.selectedID,
                  ProjectInfoStore.loopMayRun(selected: id, appInFront: NSApp.isActive) {
                if !info.isOpen { await info.pollGit(id) } else if isFirstRound { await info.refresh(id) } else { await info.poll(id) }
                isFirstRound = false
                try? await Task.sleep(for: .seconds(5))
            }
        }
    }

    /// Puts the panes of the selected project in the split, or shows the hint or the Janitor page, then gives
    /// the focus to the requested pane, else to the pane that had it last, else to the top Claude pane.
    private func refresh(focus requested: TerminalPaneView? = nil) {
        // The strip first, so the panes are placed in a split that already has its final height (KTD4).
        placeStrip()
        restartLoop()
        let project = store.selectedID.flatMap(store.project)
        placePanes(of: project?.id)
        janitorPage.isHidden = !janitor.isShown
        if janitor.isShown { hint.isHidden = true }
        window?.title = project?.name ?? "Maestro"
        guard let id = project?.id else { return }
        let remembered = lastFocus[id].flatMap { ref in sessions.panes(of: id, kind: ref.kind).dropFirst(ref.index).first }
        let panes = sessions.panes(of: id)
        window?.makeFirstResponder([requested, remembered].compactMap { $0 }.first(where: panes.contains)
            ?? sessions.panes(of: id, kind: .claude).first)
        updateMarks()
    }

    /// Puts every pane of the project in a container in its column, with the dividers at the shares of the layout.
    /// The issue pane of the project stands between the two columns, over the full height.
    private func placePanes(of id: Project.ID?) {
        let layout = id.map(sessions.layout) ?? PaneLayout()
        let views = Self.kinds.map { kind in id.map { sessions.panes(of: $0, kind: kind) } ?? [] }
        for (column, panes) in zip(columns, views) {
            column.arrangedSubviews.forEach { $0.removeFromSuperview() }
            for pane in panes {
                pane.onFocusChange = { [weak self] in
                    // AppKit sets the first responder only after the pane took the focus.
                    DispatchQueue.main.async { self?.focusChanged() }
                }
                column.addArrangedSubview(PaneContainerView(pane: pane, target: self))
            }
        }
        splitView.arrangedSubviews.filter { $0 is IssuePaneView }.forEach { $0.removeFromSuperview() }
        let isEmpty = views.allSatisfy(\.isEmpty)
        splitView.isHidden = isEmpty
        hint.isHidden = !isEmpty
        guard let id, !isEmpty else { return }
        if let issuePane = issuePanes[id] { splitView.insertArrangedSubview(issuePane, at: 1) }
        splitView.adjustSubviews()
        let shell = splitView.bounds.width * dividerFraction(of: id)
        splitView.setPosition(shell, ofDividerAt: 0)
        if issuePanes[id] != nil {
            // The shell keeps its share; the issue pane takes at most half of what is left, Claude gets the rest.
            let rest = splitView.bounds.width - shell - 2 * splitView.dividerThickness
            splitView.setPosition(shell + splitView.dividerThickness + min(Self.issueWidth, rest / 2), ofDividerAt: 1)
        }
        for (column, kind) in zip(columns, Self.kinds) {
            column.adjustSubviews()
            let slots = layout.slots(kind)
            let height = column.bounds.height - column.dividerThickness * CGFloat(slots.count - 1)
            var top: CGFloat = 0
            for (index, slot) in slots.dropLast().enumerated() {
                top += slot.share * height
                column.setPosition(top + CGFloat(index) * column.dividerThickness, ofDividerAt: index)
            }
        }
    }

    /// The containers of the visible panes.
    private var containers: [PaneContainerView] {
        columns.flatMap(\.arrangedSubviews).compactMap { $0 as? PaneContainerView }
    }

    /// The pane with the focus; nil while a sheet covers the window.
    private var focusedPane: TerminalPaneView? {
        window?.attachedSheet == nil ? window?.firstResponder as? TerminalPaneView : nil
    }

    /// Remembers the slot with the focus for its project and redraws the marks.
    private func focusChanged() {
        if let pane = window?.firstResponder as? TerminalPaneView, case let (id, ref)? = sessions.locate(pane) {
            remember(ref, for: id)
        }
        updateMarks()
    }

    /// Remembers the slot that has the focus in a project, and its index when it is a Claude pane.
    private func remember(_ ref: PaneRef?, for id: Project.ID) {
        lastFocus[id] = ref
        if let ref, ref.kind == .claude { lastClaude[id] = ref.index }
    }

    /// Brings the focus and waiting marks and the buttons of the visible panes up to date.
    func updateMarks() {
        guard let id = store.selectedID else { return }
        let focused = window?.firstResponder as? TerminalPaneView
        for container in containers {
            let count = sessions.panes(of: id, kind: container.pane.spec.kind).count
            container.mark(focused: container.pane === focused,
                           waiting: tracker.state(ofPane: container.pane.spec.pane) == .waiting,
                           canAdd: count < PaneLayout.maxSlots, canClose: count > 1)
        }
    }

    // MARK: Actions

    /// Selects a project and starts it when nothing runs yet; false when its folder is gone, said with an alert
    /// unless `alertWhenFolderGone` is false.
    @discardableResult func select(_ id: Project.ID, alertWhenFolderGone: Bool = true) -> Bool {
        if store.status(of: id) == .inactive { store.setStatus(.active, for: id) }
        if store.status(of: id) == .active {
            guard let project = store.project(id) else { return false }
            guard sessions.start(project) else {
                if alertWhenFolderGone {
                    let alert = NSAlert()
                    alert.messageText = "De folder van \(project.name) bestaat niet"
                    alert.informativeText = project.path
                    alert.runModal()
                }
                return false
            }
            // From active to running: the strip opens again and the summary is checked for missed work.
            info.started(id)
        }
        show(id)
        return true
    }

    func stop(_ id: Project.ID) {
        let next = successor(of: id)
        stopSessions(of: id)
        if store.selectedID == id { store.select(nil) }
        showOrRefresh(next)
    }

    /// 'Afsluiten': sends `/clear` to every Claude pane that takes input and stops the project once each gave
    /// its new session line, or after three seconds, so the next start begins with empty conversations.
    func clearAndStop(_ id: Project.ID) {
        closing.insert(id)
        var pending = Set(sessions.panes(of: id, kind: .claude).map(\.spec.pane)
            .filter { sessions.send("/clear", to: $0, submit: true) })
        var isDone = false
        let finish = { [weak self] in
            // HP may have stopped the project himself meanwhile, or started it again after this stop.
            guard let self, !isDone else { return }
            isDone = true
            closing.remove(id)
            if store.status(of: id) == .running { stop(id) }
        }
        guard !pending.isEmpty else { return finish() }
        for pane in pending {
            sessions.atNextSession(of: pane) { _ in
                pending.remove(pane)
                if pending.isEmpty { finish() }
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { finish() }
    }

    /// Moves a project out of the bar; a running one is stopped first.
    func deactivate(_ id: Project.ID) {
        let next = successor(of: id)
        if store.status(of: id) == .running { stopSessions(of: id) }
        store.setStatus(.inactive, for: id)
        showOrRefresh(next)
    }

    /// The running project that takes over when the visible project goes away; asked before it leaves the bar.
    private func successor(of id: Project.ID) -> Project.ID? {
        store.selectedID == id ? store.nextRunning(after: id) : nil
    }

    private func showOrRefresh(_ next: Project.ID?) {
        if let next { show(next) } else { refresh() }
    }

    /// The one place where a running project stops; its summary follows in the background.
    private func stopSessions(of id: Project.ID) {
        issuePanes[id] = nil
        sessions.stop(id)
        info.stopped(id)
    }

    func remove(_ id: Project.ID) {
        store.remove(id)
        issuePanes[id] = nil
        UserDefaults.standard.removeObject(forKey: Self.dividerKey(id))
        icons.forget(id)
        info.forget(id)
        refresh()
    }

    func rename(_ id: Project.ID) {
        guard let project = store.project(id) else { return }
        if let name = ask("Naam wijzigen", value: project.name) { store.rename(id, to: name) }
        refresh()
    }

    /// Renames without a dialog, for the phone; false for a name that is empty after trimming.
    func rename(_ id: Project.ID, to name: String) -> Bool {
        let renamed = store.rename(id, to: name.trimmingCharacters(in: .whitespacesAndNewlines))
        refresh()
        return renamed
    }

    /// Sets the website whose favicon is the icon; an accepted one starts a search round.
    func editWebsite(_ id: Project.ID) {
        guard let project = store.project(id) else { return }
        if let website = ask("Website van \(project.name)", value: project.website ?? "") {
            if store.setWebsite(website, for: id) { icons.searchAgain(id) } else { warnInvalidWebsite() }
        }
        refresh()
    }

    /// Sets, changes or clears one link of the strip; the app no longer overwrites it (R62).
    func editLink(_ kind: LinkKind, of id: Project.ID) {
        guard let project = store.project(id) else { return }
        let current = project.linkOverrides?[kind] ?? info.info(id).links[kind]?.absoluteString ?? ""
        guard let link = ask("\(kind.rawValue.capitalized)-link van \(project.name)", value: current) else { return }
        if store.setLink(link, kind: kind, for: id) { restartLoop() } else { warnInvalidWebsite() }
    }

    /// Forgets HP's own links, so a cleared link can be found again.
    func findLinksAgain(_ id: Project.ID) {
        store.clearLinkOverrides(for: id)
        restartLoop()
    }

    func refreshSummary(_ id: Project.ID) { info.refreshSummary(id) }

    /// Closes or opens the strip of the selected project (Cmd+I); without selection nothing happens.
    @objc func toggleStrip(_ sender: Any?) {
        info.toggle()
        placeStrip()
        restartLoop()
    }

    private func warnInvalidWebsite() {
        let alert = NSAlert()
        alert.messageText = "Dat is geen geldige website."
        alert.runModal()
    }

    func chooseIcon(_ id: Project.ID) {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        panel.directoryURL = store.project(id).map { URL(fileURLWithPath: $0.path) }
        panel.prompt = "Kies"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        icons.setCustom(imageAt: url, for: id)
    }

    func addProject() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.prompt = "Voeg toe"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        // The folder of a running project selects that project.
        let project = store.add(path: url.path)
        if store.status(of: project.id) == .running { show(project.id) }
        icons.search(project.id)
    }

    /// Adds a pane below the pane of a clicked + button, or below the pane with the focus (Cmd+D); at three nothing happens.
    @objc func splitPane(_ sender: Any?) {
        if let pane = pane(for: sender) { sessions.addPane(below: pane) }
    }

    /// Closes the pane of a clicked x button, or the pane with the focus (Cmd+W); the last of a column stays.
    @objc func closePane(_ sender: Any?) {
        if let pane = pane(for: sender) { sessions.closePane(pane) }
    }

    /// Moves the focus to the neighbouring pane in the direction of the menu item (Cmd+Option+arrow).
    @objc func moveFocus(_ sender: NSMenuItem) {
        guard let direction = sender.representedObject as? PaneDirection, let pane = focusedPane,
              case let (id, ref)? = sessions.locate(pane),
              let next = sessions.layout(of: id).neighbour(of: ref, direction) else { return }
        window?.makeFirstResponder(sessions.panes(of: id, kind: next.kind).dropFirst(next.index).first)
    }

    /// The pane an action is for: the pane of the clicked container button, else the pane with the focus.
    private func pane(for sender: Any?) -> TerminalPaneView? {
        let container = (sender as? NSView).flatMap { sequence(first: $0, next: \.superview).lazy
            .compactMap { $0 as? PaneContainerView }.first }
        return container?.pane ?? focusedPane
    }

    @objc func selectTile(_ sender: NSMenuItem) {
        let bar = store.barProjects
        if sender.tag < bar.count { select(bar[sender.tag].id) }
    }

    @objc func jumpToWaiting(_ sender: Any?) {
        if let id = tracker.nextWaiting(in: store.barProjects.map(\.id), after: store.selectedID) { select(id) }
    }

    @objc func showQuickOpen(_ sender: Any?) {
        guard let window, window.attachedSheet == nil else { return }
        QuickOpenPanel.present(on: window, projects: store.barProjects + store.inactiveProjects) { [weak self] in self?.select($0) }
    }

    /// Shows the Janitor page with a fresh list. The visible project is left as in `show`; its terminals and
    /// those of every other project keep running (R83).
    func showJanitor() {
        if let previous = store.selectedID { tracker.leave(previous) }
        store.deselect()
        janitor.open()
        refresh()
    }

    /// A click on an issue of the Janitor page: opens its project, new when no project lies on or above its
    /// folder, with the strip open, shows the issue between the two columns and puts the command ready
    /// in a Claude pane. A row whose opening or closing runs ignores the click. A gone folder gets an alert
    /// unless `alertWhenFolderGone` is false.
    @discardableResult func openIssue(_ issue: JanitorIssue, alertWhenFolderGone: Bool = true) -> IssueOpening {
        guard janitor.begin(issue.id) else { return .busy }
        defer { janitor.end(issue.id) }
        let project: Project
        switch issue.route(in: store.projects) {
        case .unknown(let reason):
            janitor.message = reason
            return .unknown(reason)
        case .project(let found): project = found
        case .folder(let path):
            project = store.add(path: path, name: issue.project)
            icons.search(project.id)
        }
        // Before the project is shown, so its panes are placed once, next to the issue pane. A second issue in
        // the project takes the place of the first.
        let pane = IssuePaneView(issue: issue.id, project: issue.project, target: self)
        issuePanes[project.id] = pane
        guard select(project.id, alertWhenFolderGone: alertWhenFolderGone) else {
            issuePanes[project.id] = nil
            return .folderGone
        }
        // HP may have closed the strip of a project that already ran; the button and the message live there (KTD11).
        if !info.isOpen { toggleStrip(nil) }
        info.rememberIssue(issue.id, for: project.id)
        Task { [janitor] in pane.show(html: await janitor.html(issue.id)) }
        prefill(issue, in: project)
        return .opened(PaneRef(kind: .claude, index: sessions.panes(of: project.id, kind: .claude).count - 1))
    }

    /// The number of the issue whose pane the project shows; nil without issue pane.
    func issueShown(in id: Project.ID) -> String? { issuePanes[id] == nil ? nil : info.issue(id) }

    /// The x of the issue pane: takes it away; the issue itself stays open.
    @objc func closeIssuePane(_ sender: Any?) {
        guard let id = store.selectedID else { return }
        issuePanes[id] = nil
        refresh()
    }

    /// Puts the command of an issue on the prompt of the bottom Claude pane, once that pane takes input (R94).
    /// A click on an issue never adds a pane. What stood on the prompt goes first, so an earlier issue is replaced.
    private func prefill(_ issue: JanitorIssue, in project: Project) {
        let id = project.id
        guard let bottom = sessions.panes(of: id, kind: .claude).last?.spec.pane else { return }
        sessions.whenReady(bottom) { [weak self, sessions] _ in
            // The issue was closed or replaced meanwhile.
            guard self?.info.issue(id) == issue.id else { return }
            sessions.prefill(issue.prefill, in: bottom, clearingFirst: true)
        }
    }

    /// A click on a button of the command bar: puts the command on the prompt of the active Claude pane and
    /// sends it; with Shift it only stands ready, with a space behind it so HP can type on. A pane that takes
    /// no input yet gets nothing and the Mac beeps.
    func runCommand(_ command: String) {
        guard let id = store.selectedID else { return }
        let panes = sessions.panes(of: id, kind: .claude)
        let active = CommandBar.activePane(focused: focusedPane.flatMap(sessions.locate)?.ref,
                                           lastUsed: lastClaude[id], count: panes.count)
        let isReady = NSEvent.modifierFlags.contains(.shift)
        let isSent = active.map { sessions.send(command + (isReady ? " " : ""), to: panes[$0].spec.pane, submit: !isReady) }
        if isSent != true { NSSound.beep() }
    }

    /// The edit button of the command bar: the commands in a text field, one per line. Saving replaces the
    /// buttons at once, in every project.
    func editCommands() {
        let text = NSTextView(frame: NSRect(x: 0, y: 0, width: 420, height: 180))
        text.string = commands.text
        text.font = .monospacedSystemFont(ofSize: 12, weight: .regular)
        text.isRichText = false
        text.allowsUndo = true
        // A command is taken literally: no curly quotes and no dash for two hyphens.
        text.isAutomaticQuoteSubstitutionEnabled = false
        text.isAutomaticDashSubstitutionEnabled = false
        text.isAutomaticTextReplacementEnabled = false
        text.autoresizingMask = .width
        let scroll = NSScrollView(frame: text.frame)
        scroll.documentView = text
        scroll.hasVerticalScroller = true
        scroll.borderType = .bezelBorder
        let hint = "Eén commando per regel. Met titel=commando krijgt een knop een eigen titel, met #RRGGBB aan het eind een kleur. Een lege regel geeft een scheider."
        if confirm("Knoppen van de commandobalk", hint: hint, field: scroll, focus: text) { commands.save(text.string) }
    }

    /// The button in the strip: closes the issue that was opened in the project, without asking (R96, R97).
    /// A closed issue is forgotten; what went wrong becomes the message of the project.
    func closeIssue(of id: Project.ID) {
        guard let issue = info.issue(id), janitor.begin(issue) else { return }
        Task {
            let result = await janitor.closeIssue(issue)
            janitor.end(issue)
            // Another issue was opened in the project while this one closed.
            guard info.issue(id) == issue else { return }
            if result.closed {
                info.forgetIssue(for: id)
                issuePanes[id] = nil
                if store.selectedID == id { refresh() }
            }
            info.setMessage(result.message, for: id)
        }
    }

    /// Makes a running project the visible one. Leaving the previous one clears its waiting state, and so
    /// does selecting the project that is already visible: HP has seen it (R13).
    /// The pane that waits longest gets the focus; it is asked before leaving clears it (KTD11).
    private func show(_ id: Project.ID) {
        let waiting = tracker.longestWaiting(in: id).flatMap { pane in sessions.panes(of: id).first { $0.spec.pane == pane } }
        if let previous = store.selectedID { tracker.leave(previous) }
        store.select(id)
        janitor.isShown = false
        refresh(focus: waiting)
    }

    /// Asks for one line of text; nil when HP cancels.
    private func ask(_ title: String, value: String) -> String? {
        let field = NSTextField(string: value)
        field.frame = NSRect(x: 0, y: 0, width: 260, height: 24)
        return confirm(title, field: field, focus: field) ? field.stringValue : nil
    }

    /// Shows a dialog around a field, with the focus in it; true when HP saves.
    private func confirm(_ title: String, hint: String = "", field: NSView, focus: NSView) -> Bool {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = hint
        alert.accessoryView = field
        alert.addButton(withTitle: "Bewaar")
        alert.addButton(withTitle: "Annuleer")
        alert.window.initialFirstResponder = focus
        return alert.runModal() == .alertFirstButtonReturn
    }
}
