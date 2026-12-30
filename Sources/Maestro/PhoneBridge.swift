import AppKit
import MaestroCore
import os

/// An answer of the bridge: an HTTP status and a value the server encodes off the main actor (KTD14).
struct PhoneReply: Sendable {
    let status: Int
    let body: (any Encodable & Sendable)?

    static func ok(_ body: (any Encodable & Sendable)? = nil) -> PhoneReply { PhoneReply(status: 200, body: body ?? PhoneOK()) }

    static func error(_ status: Int, _ message: String) -> PhoneReply { PhoneReply(status: status, body: PhoneError(error: message)) }

    static let changed = error(409, "De pane is veranderd")
    static let closing = error(409, "Het project wordt afgesloten")
}

struct PhoneOK: Codable, Sendable { var ok = true }

struct PhoneError: Codable, Sendable { let error: String }

/// What a notification carries: the project name and a deep link, never conversation text (KTD11).
private struct PushPayload: Encodable { let title: String, url: String }

/// A pane as the bridge sees it; the server adds the chat, which it reads off the main actor (KTD5).
struct PhonePaneSnapshot: Sendable {
    var view: PhonePaneView
    /// The folder and conversation whose chat goes in the view; nil for a shell or a Claude without session line.
    var conversation: (projectPath: String, session: String)?
}

/// Answers the phone from the state of the app and carries out its actions, always on the main actor and
/// without an `await` between reading the screen and sending keys (KTD7, KTD14).
@MainActor final class PhoneBridge {
    /// The wait before an Enter or a paste that follows a key, as `TerminalPaneView.submit` does (KTD7).
    private static let step: Duration = .milliseconds(100)
    private static let log = Logger(subsystem: "Maestro", category: "Phone")

    private let store: ProjectStore
    private let tracker: AttentionTracker
    private let sessions: SessionManager
    private let info: ProjectInfoStore
    private let janitor: JanitorState
    private let commands: CommandBarState
    private unowned let window: MainWindowController
    private let support: URL
    /// Nil when the key pair could not be loaded; then the phone cannot subscribe.
    private let push: WebPush?
    private let throttle = PushThrottle(macInUse: PhoneBridge.macInUse)
    private var loggedNoContact = false

    init(store: ProjectStore, tracker: AttentionTracker, sessions: SessionManager, info: ProjectInfoStore,
         janitor: JanitorState, commands: CommandBarState, window: MainWindowController, support: URL) {
        (self.store, self.tracker, self.sessions, self.info) = (store, tracker, sessions, info)
        (self.janitor, self.commands, self.window, self.support) = (janitor, commands, window, support)
        do {
            push = try WebPush(supportFolder: support)
        } catch {
            push = nil
            Self.log.error("Could not load the push key pair: \(error)")
        }
    }

    /// Every known project, for the icons the server may hand out (KTD13).
    var projectIDs: Set<Project.ID> { Set(store.projects.map(\.id)) }

    // MARK: Reading

    /// The folder of a known project, for the file browser; the server does the IO (KTD1).
    func projectPath(_ id: Project.ID) -> String? { store.project(id)?.path }

    func home() -> PhoneHome {
        let groups = JanitorIssue.groups(janitor.issues ?? [])
        let issues = (groups.errors + groups.security + groups.waiting).map { issue in
            let summary = janitor.summaries[issue.id]
            let project: Project.ID? = if case .project(let found) = issue.route(in: store.projects) { found.id } else { nil }
            // What the Janitor page shows, with the subject until the summary is made (R155).
            return PhoneIssue(id: issue.id, project: project, place: issue.place,
                              severity: issue.isSecurity ? issue.severity : "", status: issue.status,
                              updated: issue.updatedText(),
                              description: summary?.description ?? issue.shortDescription,
                              action: summary?.action ?? "", security: issue.isSecurity,
                              waiting: issue.isWaitingExternal)
        }
        return PhoneHome(projects: store.projects, status: store.status(of:), waiting: tracker.waitingPanes(),
                         issues: issues, commands: CommandBar.parse(commands.text)) { [self] project in
            PhoneProject(project, state: tracker.state(of: project.id), gitDot: info.info(project.id).git?.dot,
                         panes: tabs(of: project.id), issue: window.issueShown(in: project.id))
        }
    }

    /// The mail of the issue whose pane the Mac shows for the project, read again from Janitor; nil without issue
    /// pane. A mail Janitor does not give is a page that says so.
    func issueHTML(_ project: Project.ID) async -> String? {
        guard let issue = window.issueShown(in: project) else { return nil }
        return await janitor.html(issue) ?? PhoneIssuePage.unreadable
    }

    /// A pane at its place; 404 when the project does not run or the slot is empty. `keys` asks for the screen text
    /// with keys also at a choice or the settings panel; a plain prompt with a session never gets it.
    func pane(_ ref: PhonePaneRef, keys: Bool = false) -> Result<PhonePaneSnapshot, PhoneReplyError> {
        // The open pane page asks this every 2 seconds, so this pane gets no notification while HP looks at it (KTD11).
        throttle.phoneViews(ref)
        guard let project = store.project(ref.project), let id = sessions.pane(at: ref.pane, in: ref.project) else {
            return .failure(PhoneReplyError(.error(404, "Deze pane draait niet")))
        }
        let lines = sessions.screen(of: id)?.lines ?? []
        guard ref.pane.kind == .claude else {
            return .success(PhonePaneSnapshot(view: PhonePaneView(pane: ref, paneID: id, ready: true, screen: Self.screenText(lines))))
        }
        let session = sessions.conversation(of: id)
        var view = PhonePaneView(pane: ref, paneID: id, ready: false)
        let reading = ChoiceScreen.read(lines)
        // The screen text with keys, so HP can always go on from the phone (KTD4, KTD5).
        let withKeys = switch reading {
        case .answerOnMac, .trustDialog: true
        case .nothing: session == nil
        case .choice, .panel: session == nil || keys
        }
        if withKeys {
            (view.screen, view.keys) = (Self.screenText(lines), true)
            return .success(PhonePaneSnapshot(view: view))
        }
        switch reading {
        case .choice(let choice, _): (view.ready, view.choice) = (true, choice)
        // The screen text instead of the chat, which never holds the panel, and 'Sluiten' (Esc).
        case .panel(let text):
            (view.screen, view.choice) = (text, ChoiceScreen.panelChoice)
            return .success(PhonePaneSnapshot(view: view))
        default: view.ready = true
        }
        return .success(PhonePaneSnapshot(view: view, conversation: session.map { (project.path, $0) }))
    }

    /// The rows of the live screen without trailing spaces and without blank rows at the end.
    private static func screenText(_ lines: [String]) -> String {
        lines.map { String($0.reversed().drop(while: \.isWhitespace).reversed()) }
            .reversed().drop(while: \.isEmpty).reversed().joined(separator: "\n")
    }

    // MARK: Actions

    /// Text to a pane: a shell types it, Claude gets it pasted with Enter, or in the free-text field of an open choice.
    /// An empty text pastes nothing, so with `submit` Claude gets only the Enter.
    func send(_ request: PhoneSendRequest) -> PhoneReply {
        if window.closing.contains(request.pane.project) { return .closing }
        // A command button sends a slash command; it never answers an open choice (KTD8).
        let action = ChoiceScreen.Action(text: request.text, in: request.pane.pane.kind)
        let (now, reading, decision) = decide(request.pane, paneID: request.paneID, fingerprint: request.fingerprint,
                                              action: action)
        guard let now else { return .changed }
        switch decision {
        case .send where request.pane.pane.kind == .shell:
            return sessions.type(request.text, inShell: now) ? .ok() : .changed
        case .send:
            let sent = sessions.send(request.text, to: now, submit: request.submit, takeFocus: false) { [self] in
                // A choice that came up since the paste would take the Enter (KTD7).
                ChoiceScreen.read(sessions.screen(of: now)?.lines ?? []) != .nothing
            }
            return sent ? .ok() : .changed
        case .freeText(let key):
            guard case .choice(let shown, _) = reading else { return .changed }
            sendFreeText(request.text, key: key, to: now, in: request.pane.project, fingerprint: shown.fingerprint)
            return .ok()
        case .keys, .conflict:
            return .changed
        case .refuse:
            return .error(422, "Deze pane neemt nu geen invoer")
        }
    }

    /// Puts the path of a stored file on the prompt of a Claude pane, without Enter and without the focus, as a file
    /// dropped on the pane on the Mac does; Claude Code shows a pasted image path as [Image #1]. Decided as plain text
    /// and not through `Action(text:in:)`, because a path starts with `/` and would count as a command.
    func attach(_ ref: PhonePaneRef, paneID: PaneID, path: String) -> PhoneReply {
        if window.closing.contains(ref.project) { return .closing }
        guard ref.pane.kind == .claude else { return .error(422, "Een bijlage kan alleen naar Claude") }
        let (now, _, decision) = decide(ref, paneID: paneID, fingerprint: nil, action: .text)
        switch decision {
        case .send:
            guard let now else { return .changed }
            return sessions.send(DroppedFiles.pasteText([path]), to: now, submit: false, takeFocus: false) ? .ok() : .changed
        case .refuse: return .error(422, "Deze pane neemt nu geen invoer")
        default: return .changed
        }
    }

    /// Picks an option of the choice on screen with its digit, or with `next` goes on after a question with check boxes.
    func choose(_ request: PhoneChooseRequest) -> PhoneReply {
        sendKeys(request.pane, paneID: request.paneID, fingerprint: request.fingerprint,
                 action: request.next ? .next : .choose(request.index), refused: "Deze keuze kan niet vanaf de telefoon")
    }

    /// One key from the view with screen text and keys (KTD1, KTD2).
    func keys(_ request: PhoneKeysRequest) -> PhoneReply {
        sendKeys(request.pane, paneID: request.paneID, fingerprint: nil, action: .key(request.key),
                 refused: "Deze pane neemt nu geen toetsen")
    }

    /// Sends the keys the decision gives; 409 when the pane or the choice changed, 422 with `refused` otherwise.
    private func sendKeys(_ ref: PhonePaneRef, paneID: PaneID, fingerprint: String?, action: ChoiceScreen.Action,
                          refused: String) -> PhoneReply {
        if window.closing.contains(ref.project) { return .closing }
        let (now, _, decision) = decide(ref, paneID: paneID, fingerprint: fingerprint, action: action)
        switch decision {
        case .keys(let keys):
            guard let now, let view = view(of: now, in: ref.project) else { return .changed }
            view.send(txt: keys)
            return .ok()
        case .refuse: return .error(422, refused)
        default: return .changed
        }
    }

    /// Starts a project like a click on its tile: the Mac shows it too, and a gone folder gives no alert (KTD9).
    func start(_ request: PhoneProjectRequest) -> PhoneReply {
        if window.closing.contains(request.project) { return .closing }
        guard let project = store.project(request.project) else { return .error(404, "Onbekend project") }
        return window.select(project.id, alertWhenFolderGone: false)
            ? .ok() : .error(422, "De folder van \(project.name) bestaat niet")
    }

    func stop(_ request: PhoneProjectRequest) -> PhoneReply {
        onKnownProject(request.project) { if store.status(of: $0) == .running { window.stop($0) } }
    }

    /// 'Afsluiten' like the tile menu: `/clear` to every Claude pane, then stop.
    func close(_ request: PhoneProjectRequest) -> PhoneReply {
        onKnownProject(request.project) { if store.status(of: $0) == .running { window.clearAndStop($0) } }
    }

    func deactivate(_ request: PhoneProjectRequest) -> PhoneReply {
        onKnownProject(request.project) { window.deactivate($0) }
    }

    func rename(_ request: PhoneRenameRequest) -> PhoneReply {
        if window.closing.contains(request.project) { return .closing }
        guard store.project(request.project) != nil else { return .error(404, "Onbekend project") }
        return window.rename(request.project, to: request.name) ? .ok() : .error(422, "Een lege naam kan niet")
    }

    /// Runs a project action unless the project is unknown or being closed.
    private func onKnownProject(_ id: Project.ID, _ action: (Project.ID) -> Void) -> PhoneReply {
        if window.closing.contains(id) { return .closing }
        guard store.project(id) != nil else { return .error(404, "Onbekend project") }
        action(id)
        return .ok()
    }

    /// Opens an issue like a click on the Janitor page and answers with the Claude pane that gets the command.
    func openIssue(_ request: PhoneJanitorOpenRequest) -> PhoneReply {
        guard let issue = janitor.issues?.first(where: { $0.id == request.issue }) else {
            return .error(404, "Onbekend issue")
        }
        if case .project(let project) = issue.route(in: store.projects), window.closing.contains(project.id) {
            return .closing
        }
        switch window.openIssue(issue, alertWhenFolderGone: false) {
        case .opened(let ref):
            guard let id = store.selectedID else { return .changed }
            return .ok(PhonePaneRef(project: id, pane: ref))
        case .busy: return .error(409, "Dit issue wordt al geopend of gesloten")
        case .unknown(let reason): return .error(422, reason)
        case .folderGone: return .error(422, "De folder van dit issue bestaat niet")
        }
    }

    /// Closes an issue like the cross on the Janitor page and answers once the list is read again (R97).
    func closeIssue(_ request: PhoneJanitorOpenRequest) async -> PhoneReply {
        guard janitor.issues?.contains(where: { $0.id == request.issue }) == true else { return .error(404, "Onbekend issue") }
        guard janitor.begin(request.issue) else { return .error(409, "Dit issue wordt al geopend of gesloten") }
        let outcome = await janitor.closeIssue(request.issue)
        janitor.end(request.issue)
        await janitor.load()
        return outcome.closed ? .ok() : .error(422, outcome.message ?? outcome.error)
    }

    // MARK: Notifications

    func pushKey() -> PhoneReply {
        guard let push else { return .error(503, "Meldingen zijn niet beschikbaar") }
        return .ok(PhonePushKey(key: push.publicKey.base64EncodedString()))
    }

    /// Stores the subscription of the phone; only an https endpoint on a known push service is taken (KTD10).
    func subscribe(_ subscription: PushSubscription) -> PhoneReply {
        guard push != nil else { return .error(503, "Meldingen zijn niet beschikbaar") }
        do {
            try PushSubscriptions.add(subscription, in: support)
            return .ok()
        } catch WebPushError.invalidSubscription {
            return .error(422, "Dit abonnement wordt niet aangenomen")
        } catch {
            Self.log.error("Could not store a push subscription: \(error)")
            return .error(500, "Abonnement niet bewaard")
        }
    }

    /// Whether HP is working on the Mac, in any app. `~0` is `kCGAnyInputEventType`; none of these reads needs a permission.
    /// A closed lid without an external screen leaves no active display.
    private static func macInUse() -> Bool {
        var displays: UInt32 = 0
        CGGetActiveDisplayList(0, nil, &displays)
        let session = CGSessionCopyCurrentDictionary() as? [String: Any]
        return PushThrottle.macInUse(
            idle: CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: CGEventType(rawValue: ~0)!),
            locked: session?["CGSSessionScreenIsLocked"] as? Bool ?? false, awakeDisplays: Int(displays))
    }

    /// A Claude pane went from busy to waiting: notify the phone, unless `PushThrottle` holds it back (KTD11).
    /// Sending runs in a task that the main actor never waits for.
    func notifyWaiting(_ pane: PaneID) {
        guard let push else { return Self.log.notice("No notification: push is not available") }
        guard let id = tracker.project(ofPane: pane), let project = store.project(id),
              let view = sessions.panes(of: id).first(where: { $0.spec.pane == pane }),
              let place = sessions.locate(view).map({ PhonePaneRef(project: $0.project, pane: $0.ref) })
        else { return Self.log.notice("No notification: pane \(pane.description, privacy: .public) not found") }
        guard throttle.shouldNotify(place) else {
            return Self.log.notice("No notification for \(project.name, privacy: .public): held back by the throttle")
        }
        guard let payload = try? JSONEncoder().encode(PushPayload(
            title: project.name, url: "/#/p/\(id.uuidString)/\(place.pane.kind.rawValue)/\(place.pane.index)"))
        else { return }
        Task { [weak self] in
            do {
                try await push.send(payload, topic: WebPush.topic(for: place))
                Self.log.notice("Notification for \(project.name, privacy: .public) accepted by the push service")
            } catch WebPushError.noContact {
                // Once per run, so the log does not fill up while HP has not set it up.
                guard self?.loggedNoContact == false else { return }
                self?.loggedNoContact = true
                Self.log.error("No push-contact in the support folder; notifications are not sent")
            } catch {
                Self.log.error("A push notification failed: \(String(describing: error), privacy: .public)")
            }
        }
    }

    // MARK: Helpers

    /// The tabs of a running project, the Claudes first, each column top first (R139).
    private func tabs(of id: Project.ID) -> [PhonePane] {
        [PaneKind.claude, .shell].flatMap { kind in
            sessions.panes(of: id, kind: kind).enumerated().map { index, view in
                let pane = view.spec.pane
                return PhonePane(ref: PaneRef(kind: kind, index: index), paneID: pane, state: tracker.state(ofPane: pane) ?? .idle)
            }
        }
    }

    /// Reads the pane at the place and its screen now, and decides the action (KTD7); nil pane when the slot is empty.
    private func decide(_ ref: PhonePaneRef, paneID: PaneID, fingerprint: String?, action: ChoiceScreen.Action)
        -> (PaneID?, ChoiceScreen.Reading, ChoiceScreen.Decision) {
        let now = sessions.pane(at: ref.pane, in: ref.project)
        let reading = ref.pane.kind == .claude ? ChoiceScreen.read(now.flatMap { sessions.screen(of: $0)?.lines } ?? []) : .nothing
        let decision = ChoiceScreen.decide(paneThen: paneID, paneNow: now, fingerprintThen: fingerprint, screen: reading,
                                           hasSession: now.flatMap(sessions.conversation(of:)) != nil,
                                           kind: ref.pane.kind, action: action)
        return (now, reading, decision)
    }

    /// The key of the free-text field, then after a step the paste and its Enter. Each step reads the screen again
    /// and stops when another choice came up; a paste that replaced the label of the field reads as `answerOnMac`.
    private func sendFreeText(_ text: String, key: String, to pane: PaneID, in project: Project.ID, fingerprint: String) {
        view(of: pane, in: project)?.send(txt: key)
        let stillShown = { [sessions] (allowAnswered: Bool) -> Bool in
            switch ChoiceScreen.read(sessions.screen(of: pane)?.lines ?? []) {
            case .choice(let choice, _): choice.fingerprint == fingerprint
            case .answerOnMac: allowAnswered
            case .nothing, .trustDialog, .panel: false
            }
        }
        Task { [sessions] in
            try? await Task.sleep(for: Self.step)
            guard stillShown(false) else { return }
            sessions.send(text, to: pane, submit: true, takeFocus: false) { !stillShown(true) }
        }
    }

    private func view(of pane: PaneID, in project: Project.ID) -> TerminalPaneView? {
        sessions.panes(of: project).first { $0.spec.pane == pane }
    }
}

/// A reply that ends a request early, as an error so it fits a `Result`.
struct PhoneReplyError: Error {
    let reply: PhoneReply

    init(_ reply: PhoneReply) { self.reply = reply }
}
