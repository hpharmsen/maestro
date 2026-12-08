import Foundation

/// A pane as the phone names it: project plus column and slot; the pane id is the check (KTD4).
public struct PhonePaneRef: Codable, Hashable, Sendable {
    public let project: Project.ID
    public let pane: PaneRef

    public init(project: Project.ID, pane: PaneRef) {
        self.project = project
        self.pane = pane
    }
}

/// One pane of a project, as a tab.
public struct PhonePane: Codable, Hashable, Sendable {
    public var ref: PaneRef
    public var paneID: PaneID
    public var state: AttentionState

    public init(ref: PaneRef, paneID: PaneID, state: AttentionState) {
        self.ref = ref
        self.paneID = paneID
        self.state = state
    }
}

/// A running or active project on the home page, like its tile.
public struct PhoneProject: Codable, Hashable, Sendable {
    public var id: Project.ID
    public var name: String
    public var state: AttentionState
    public var gitDot: GitDot?
    /// In layout order.
    public var panes: [PhonePane]

    public init(_ project: Project, state: AttentionState, gitDot: GitDot?, panes: [PhonePane]) {
        id = project.id
        name = project.name
        self.state = state
        self.gitDot = gitDot
        self.panes = panes
    }
}

/// An inactive project: a line of text.
public struct PhoneProjectName: Codable, Hashable, Sendable {
    public var id: Project.ID
    public var name: String
}

/// A pane that waits for HP, with its project.
public struct PhoneWaitingPane: Codable, Hashable, Sendable {
    public var pane: PhonePaneRef
    public var paneID: PaneID
    public var projectName: String
}

/// A Janitor issue with its explanation.
public struct PhoneIssue: Codable, Hashable, Sendable {
    public var id: String
    public var project: Project.ID?
    public var subject: String
    public var explanation: String

    public init(id: String, project: Project.ID?, subject: String, explanation: String) {
        self.id = id
        self.project = project
        self.subject = subject
        self.explanation = explanation
    }
}

/// Answer to 'GET /api/home': waiting panes, running, other active and inactive projects.
public struct PhoneHome: Codable, Equatable, Sendable {
    public var waiting: [PhoneWaitingPane]
    public var running: [PhoneProject]
    public var active: [PhoneProject]
    public var inactive: [PhoneProjectName]
    public var issues: [PhoneIssue]
    public var commands: [CommandButton]

    /// Splits projects into the layers, each in bar order; waiting holds pane ids longest waiting first.
    public init(
        projects: [Project], status: (Project.ID) -> ProjectStatus, waiting: [PaneID],
        issues: [PhoneIssue] = [], commands: [CommandButton] = [], entry: (Project) -> PhoneProject
    ) {
        let sorted = projects.sorted(by: Project.barOrder)
        running = sorted.filter { status($0.id) == .running }.map(entry)
        active = sorted.filter { status($0.id) == .active }.map(entry)
        inactive = sorted.filter { status($0.id) == .inactive }.map { PhoneProjectName(id: $0.id, name: $0.name) }
        let panes = (running + active).flatMap { project in project.panes.map { ($0.paneID, (project, $0.ref)) } }
        let byID = Dictionary(panes, uniquingKeysWith: { first, _ in first })
        self.waiting = waiting.compactMap { id in
            byID[id].map { PhoneWaitingPane(pane: PhonePaneRef(project: $0.id, pane: $1), paneID: id, projectName: $0.name) }
        }
        self.issues = issues
        self.commands = commands
    }
}

/// One message of the conversation of a Claude pane.
public struct PhoneChatMessage: Codable, Hashable, Sendable {
    public enum Sender: String, Codable, Sendable { case user, claude }

    public var sender: Sender
    public var text: String
    public var time: Date?

    public init(sender: Sender, text: String, time: Date?) {
        self.sender = sender
        self.text = text
        self.time = time
    }
}

/// The choice dialog on screen; the fingerprint goes back with the answer.
public struct PhoneChoice: Codable, Hashable, Sendable {
    public var question: String
    public var labels: [String]
    public var fingerprint: String

    public init(question: String, labels: [String], fingerprint: String) {
        self.question = question
        self.labels = labels
        self.fingerprint = fingerprint
    }
}

/// Answer to 'GET /api/pane': chat for Claude, screen text for a shell or when there is no chat.
public struct PhonePaneView: Codable, Hashable, Sendable {
    public var pane: PhonePaneRef
    public var paneID: PaneID
    public var ready: Bool
    public var chat: [PhoneChatMessage]?
    public var screen: String?
    public var choice: PhoneChoice?

    public init(pane: PhonePaneRef, paneID: PaneID, ready: Bool, chat: [PhoneChatMessage]? = nil,
                screen: String? = nil, choice: PhoneChoice? = nil) {
        self.pane = pane
        self.paneID = paneID
        self.ready = ready
        self.chat = chat
        self.screen = screen
        self.choice = choice
    }
}

/// Body of 'POST /api/send': text to a pane, with the fingerprint of the choice the phone showed.
public struct PhoneSendRequest: Codable, Hashable, Sendable {
    public var pane: PhonePaneRef
    public var paneID: PaneID
    public var fingerprint: String?
    public var text: String
    public var submit: Bool

    public init(pane: PhonePaneRef, paneID: PaneID, fingerprint: String?, text: String, submit: Bool) {
        self.pane = pane
        self.paneID = paneID
        self.fingerprint = fingerprint
        self.text = text
        self.submit = submit
    }
}

/// Body of 'POST /api/choose': an option of the choice on screen.
public struct PhoneChooseRequest: Codable, Hashable, Sendable {
    public var pane: PhonePaneRef
    public var paneID: PaneID
    public var fingerprint: String
    public var index: Int

    public init(pane: PhonePaneRef, paneID: PaneID, fingerprint: String, index: Int) {
        self.pane = pane
        self.paneID = paneID
        self.fingerprint = fingerprint
        self.index = index
    }
}

/// Body of 'POST /api/start' and 'POST /api/stop'.
public struct PhoneProjectRequest: Codable, Hashable, Sendable {
    public var project: Project.ID

    public init(project: Project.ID) { self.project = project }
}

/// Body of 'POST /api/janitor/open'.
public struct PhoneJanitorOpenRequest: Codable, Hashable, Sendable {
    public var issue: String

    public init(issue: String) { self.issue = issue }
}

/// Answer to 'GET /api/push/key': the public VAPID key.
public struct PhonePushKey: Codable, Hashable, Sendable {
    public var key: String

    public init(key: String) { self.key = key }
}

/// Body of 'POST /api/push/subscribe', as the browser's 'PushSubscription.toJSON()' gives it.
public struct PhonePushSubscription: Codable, Hashable, Sendable {
    public struct Keys: Codable, Hashable, Sendable {
        public var p256dh: String
        public var auth: String

        public init(p256dh: String, auth: String) {
            self.p256dh = p256dh
            self.auth = auth
        }
    }

    public var endpoint: String
    public var keys: Keys

    public init(endpoint: String, keys: Keys) {
        self.endpoint = endpoint
        self.keys = keys
    }
}
