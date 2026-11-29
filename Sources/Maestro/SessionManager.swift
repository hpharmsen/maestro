import AppKit
import MaestroCore
import SwiftTerm

/// Owns the terminal panes of every running project, per column in the order of the slots of its layout.
@MainActor final class SessionManager: LocalProcessTerminalViewDelegate {
    private let store: ProjectStore
    private let tracker: AttentionTracker
    private let eventsPath: String
    private let settingsPath: String
    private var columns: [Project.ID: [PaneKind: [TerminalPaneView]]] = [:]
    /// Called after a pane was added or closed, with the project and the pane that should get the focus.
    var onPanesChanged: ((Project.ID, TerminalPaneView?) -> Void)?

    init(store: ProjectStore, tracker: AttentionTracker, eventsPath: String, settingsPath: String) {
        self.store = store
        self.tracker = tracker
        self.eventsPath = eventsPath
        self.settingsPath = settingsPath
    }

    /// Every pane of a project: the shells top first, then the Claudes top first.
    func panes(of id: Project.ID) -> [TerminalPaneView] { panes(of: id, kind: .shell) + panes(of: id, kind: .claude) }

    /// The panes of one column, top first, index-aligned with the slots of the layout.
    func panes(of id: Project.ID, kind: PaneKind) -> [TerminalPaneView] { columns[id]?[kind] ?? [] }

    /// The project and slot of a pane; nil for a pane that is closed or stopped.
    func locate(_ view: TerminalPaneView) -> (project: Project.ID, ref: PaneRef)? {
        for (id, column) in columns {
            for (kind, views) in column {
                if let index = views.firstIndex(where: { $0 === view }) {
                    return (id, PaneRef(kind: kind, index: index))
                }
            }
        }
        return nil
    }

    /// The layout of a project; without a stored one the default of one shell and one Claude.
    func layout(of id: Project.ID) -> PaneLayout { store.project(id)?.panes ?? PaneLayout() }

    /// Starts a pane per slot of the project's layout; false when its folder is gone.
    func start(_ project: Project) -> Bool {
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: project.path, isDirectory: &isDirectory), isDirectory.boolValue else {
            let alert = NSAlert()
            alert.messageText = "De folder van \(project.name) bestaat niet"
            alert.informativeText = project.path
            alert.runModal()
            return false
        }
        let layout = layout(of: project.id)
        columns[project.id] = [PaneKind.shell, .claude].reduce(into: [:]) { column, kind in
            column[kind] = layout.slots(kind).indices.map { index in
                let ref = PaneRef(kind: kind, index: index)
                let view = TerminalPaneView(spec: spec(kind, project, ref: ref, in: layout))
                view.processDelegate = self
                launch(view, in: project.id)
                return view
            }
        }
        linkShell(of: project.id)
        store.setStatus(.running, for: project.id)
        return true
    }

    /// Adds a pane of the same kind below the given one, with a fresh session; false when the layout refuses.
    @discardableResult func addPane(below view: TerminalPaneView) -> Bool {
        guard case let (id, ref)? = locate(view), let project = store.project(id) else { return false }
        var layout = layout(of: id)
        guard layout.add(after: ref.index, in: ref.kind) else { return false }
        let new = TerminalPaneView(spec: spec(ref.kind, project, start: .fresh))
        new.processDelegate = self
        columns[id]?[ref.kind]?.insert(new, at: ref.index + 1)
        launch(new, in: id)
        store.setPanes(layout, for: id)
        linkShell(of: id)
        onPanesChanged?(id, new)
        return true
    }

    /// Closes a pane and stops its process; false for the last pane of a column or an unknown pane.
    @discardableResult func closePane(_ view: TerminalPaneView) -> Bool {
        guard case let (id, ref)? = locate(view) else { return false }
        var layout = layout(of: id)
        guard layout.close(ref) else { return false }
        columns[id]?[ref.kind]?.remove(at: ref.index)
        hangUp(view)
        store.setPanes(layout, for: id)
        linkShell(of: id)
        // The focus goes to the pane above, or below when the closed pane was the top one.
        onPanesChanged?(id, panes(of: id, kind: ref.kind)[max(ref.index - 1, 0)])
        return true
    }

    /// Remembers the conversation of the pane that reported it; a pane that is no longer running is ignored.
    func remember(conversation: String, of pane: PaneID) {
        for (id, column) in columns {
            guard let index = column[.claude]?.firstIndex(where: { $0.spec.pane == pane }) else { continue }
            var layout = layout(of: id)
            guard layout.setConversation(conversation, at: PaneRef(kind: .claude, index: index)),
                  layout != self.layout(of: id) else { return }
            return store.setPanes(layout, for: id)
        }
    }

    /// Stops every session of a project and makes it active; the layout stays in the store.
    func stop(_ id: Project.ID) {
        columns.removeValue(forKey: id)?.values.joined().forEach(hangUp)
        store.setStatus(.active, for: id)
    }

    /// Stops every session when the app quits; blocks briefly so the processes can hang up.
    func stopAll() {
        let pids = columns.values.flatMap { $0.values.joined() }.filter(\.process.running).map(\.process.shellPid)
        columns.removeAll()
        pids.forEach { kill($0, SIGHUP) }
        guard !pids.isEmpty else { return }
        usleep(500_000)
        pids.forEach { kill($0, SIGKILL) }
    }

    /// The spec of a slot: a Claude resumes its remembered conversation, the top one without continues the last
    /// conversation of the folder, any other starts fresh (KTD5).
    private func spec(_ kind: PaneKind, _ project: Project, ref: PaneRef, in layout: PaneLayout) -> LaunchSpec {
        let slots = layout.slots(kind)
        let conversation = slots.indices.contains(ref.index) ? slots[ref.index].conversation : nil
        return spec(kind, project, start: conversation.map { .resume($0) } ?? (ref.index == 0 ? .continueLast : .fresh))
    }

    private func spec(_ kind: PaneKind, _ project: Project, start: LaunchSpec.ClaudeStart) -> LaunchSpec {
        LaunchSpec(kind: kind, projectPath: project.path, eventsPath: eventsPath, settingsPath: settingsPath,
                   start: start)
    }

    private func launch(_ view: TerminalPaneView, in project: Project.ID, spec: LaunchSpec? = nil) {
        view.start(spec)
        tracker.register(view.spec.pane, kind: view.spec.kind, project: project)
    }

    /// Points every pane of the project to the top shell, where a clicked script lands.
    private func linkShell(of id: Project.ID) {
        let shell = panes(of: id, kind: .shell).first
        panes(of: id).forEach { $0.shellPane = shell }
    }

    /// Stops the process of a pane that left its column.
    private func hangUp(_ view: TerminalPaneView) {
        tracker.unregister(view.spec.pane)
        view.onRestart = nil
        guard view.process.running else { return }
        let pid = view.process.shellPid
        // SIGHUP makes zsh clean up its own jobs; SIGKILL is the safety net.
        kill(pid, SIGHUP)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            if view.process.running { kill(pid, SIGKILL) }
        }
    }

    // MARK: LocalProcessTerminalViewDelegate

    func processTerminated(source: TerminalView, exitCode: Int32?) {
        // A pane that is no longer listed was closed or stopped on purpose.
        guard let view = source as? TerminalPaneView, case let (id, ref)? = locate(view) else { return }
        // An extra pane closes right away (KTD10).
        if panes(of: id, kind: ref.kind).count > 1 { closePane(view); return }
        tracker.unregister(view.spec.pane)
        let restart = { [weak self, weak view] in
            guard let self, let view, let project = store.project(id), case let (_, ref)? = locate(view) else { return }
            launch(view, in: id, spec: spec(ref.kind, project, ref: ref, in: layout(of: id)))
        }
        // A shell that ends gets a successor; Claude, and anything that fails right away, waits for Enter
        // so its last output stays readable.
        if ref.kind == .shell, Date().timeIntervalSince(view.startedAt) >= 2 {
            restart()
        } else {
            let name = ref.kind == .claude ? "Claude" : "De shell"
            view.feed(text: "\r\n[\(name) is gestopt. Druk op Enter om opnieuw te starten.]\r\n")
            view.onRestart = restart
        }
    }

    func sizeChanged(source: LocalProcessTerminalView, newCols: Int, newRows: Int) {}
    func setTerminalTitle(source: LocalProcessTerminalView, title: String) {}
    func hostCurrentDirectoryUpdate(source: TerminalView, directory: String?) {
        (source as? TerminalPaneView)?.reportsDirectory = directory != nil
    }
}
