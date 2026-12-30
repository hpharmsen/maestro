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
    /// The number of the issue whose pane the Mac shows for the project; left out without one.
    public var issue: String?

    public init(_ project: Project, state: AttentionState, gitDot: GitDot?, panes: [PhonePane], issue: String? = nil) {
        id = project.id
        name = project.name
        self.state = state
        self.gitDot = gitDot
        self.panes = panes
        self.issue = issue
    }
}

/// The mail of an issue as a page in the frame of the tab Issue.
public enum PhoneIssuePage {
    /// What the Mac and the phone say when Janitor does not give the mail.
    public static let unreadableText = "Het issue kon niet geladen worden"

    /// The page when Janitor does not give the mail.
    public static let unreadable = """
        <!doctype html><html lang="nl"><head><meta charset="utf-8">\
        <meta name="viewport" content="width=device-width, initial-scale=1"></head>\
        <body style="font: 16px -apple-system, sans-serif"><p>\(unreadableText)</p></body></html>
        """

    /// Puts `<base target="_blank">` in the page so a link opens in a new tab: right after `<head>`, without one
    /// after the doctype and never before it, because the mail then loses its layout.
    public static func openingLinksInNewTab(_ html: String) -> String {
        let place = html.firstRange(of: #/<head(\s[^>]*)?>/#.ignoresCase())
            ?? html.firstRange(of: #/<!doctype[^>]*>/#.ignoresCase())
        var html = html
        html.insert(contentsOf: #"<base target="_blank">"#, at: place?.upperBound ?? html.startIndex)
        return html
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

/// A Janitor issue with the facts and the two layers of its row on the Janitor page of the Mac.
public struct PhoneIssue: Codable, Hashable, Sendable {
    public var id: String
    public var project: Project.ID?
    /// The name after the number: the project, or where the finding is.
    public var place: String
    /// Only filled for a security issue.
    public var severity: String
    public var status: String
    /// When the issue last changed, as the Mac page shows it.
    public var updated: String
    /// What is wrong: the summary, else the subject.
    public var description: String
    /// What HP has to do, or empty.
    public var action: String
    /// In the group 'Security' of the Janitor page, else in 'Fouten'.
    public var security: Bool
    /// Waits on an outside party: in the group 'Wacht op extern' at the bottom, and not counted for the icon.
    public var waiting: Bool

    public init(id: String, project: Project.ID?, place: String = "", severity: String = "", status: String = "",
                updated: String = "", description: String, action: String = "", security: Bool = false,
                waiting: Bool = false) {
        (self.id, self.project, self.place, self.severity, self.status) = (id, project, place, severity, status)
        (self.updated, self.description, self.action, self.security, self.waiting) = (updated, description, action, security, waiting)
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

/// The choice dialog on screen; the fingerprint goes back with the answer.
public struct PhoneChoice: Codable, Hashable, Sendable {
    public var question: String
    public var labels: [String]
    public var fingerprint: String
    /// Whether the dialog takes an answer as text; the review of several questions does not.
    public var freeText: Bool
    /// Where a dialog of several questions is, such as "Vraag 1 van 2 · Pad"; nil for a single question.
    public var step: String?
    /// Per label whether its box is ticked; nil for a choice without check boxes.
    public var checked: [Bool]?

    public init(question: String, labels: [String], fingerprint: String, freeText: Bool = true, step: String? = nil,
                checked: [Bool]? = nil) {
        self.question = question
        self.labels = labels
        self.fingerprint = fingerprint
        self.freeText = freeText
        self.step = step
        self.checked = checked
    }
}

/// Answer to 'GET /api/pane': chat for Claude, screen text for a shell or when there is no chat.
public struct PhonePaneView: Codable, Hashable, Sendable {
    public var pane: PhonePaneRef
    public var paneID: PaneID
    public var ready: Bool
    public var chat: [ChatMessage]?
    public var screen: String?
    public var choice: PhoneChoice?
    /// The paths in Claude's messages that open a file (KTD10).
    public var links: [ChatLink]?
    /// True when the phone shows `screen` with keys below it instead of the chat; left out otherwise.
    public var keys: Bool?

    public init(pane: PhonePaneRef, paneID: PaneID, ready: Bool, chat: [ChatMessage]? = nil,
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

/// Body of 'POST /api/choose': an option of the choice on screen, or with `next` the step after a question with
/// check boxes (then `index` is ignored and may be left out).
public struct PhoneChooseRequest: Codable, Hashable, Sendable {
    public var pane: PhonePaneRef
    public var paneID: PaneID
    public var fingerprint: String
    public var index: Int
    public var next: Bool

    public init(pane: PhonePaneRef, paneID: PaneID, fingerprint: String, index: Int, next: Bool = false) {
        self.pane = pane
        self.paneID = paneID
        self.fingerprint = fingerprint
        self.index = index
        self.next = next
    }

    public init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        pane = try values.decode(PhonePaneRef.self, forKey: .pane)
        paneID = try values.decode(PaneID.self, forKey: .paneID)
        fingerprint = try values.decode(String.self, forKey: .fingerprint)
        index = try values.decodeIfPresent(Int.self, forKey: .index) ?? 0
        next = try values.decodeIfPresent(Bool.self, forKey: .next) ?? false
    }
}

/// A key the phone may send to a pane that shows its screen text (KTD1): a fixed name, never free bytes.
public enum PhoneKey: String, Codable, CaseIterable, Hashable, Sendable {
    case up, down, left, right, space, enter, esc, tab
    case one = "1", two = "2", three = "3", four = "4", five = "5", six = "6", seven = "7", eight = "8", nine = "9"

    /// The bytes for the terminal; Claude Code keeps application cursor mode off, so arrows are `ESC [ A` and so on.
    public var bytes: String {
        switch self {
        case .up: "\u{1b}[A"
        case .down: "\u{1b}[B"
        case .right: "\u{1b}[C"
        case .left: "\u{1b}[D"
        case .space: " "
        case .enter: "\r"
        case .esc: "\u{1b}"
        case .tab: "\t"
        default: rawValue
        }
    }
}

/// Body of 'POST /api/keys': one key to a pane.
public struct PhoneKeysRequest: Codable, Hashable, Sendable {
    public var pane: PhonePaneRef
    public var paneID: PaneID
    public var key: PhoneKey

    public init(pane: PhonePaneRef, paneID: PaneID, key: PhoneKey) {
        self.pane = pane
        self.paneID = paneID
        self.key = key
    }
}

/// Body of 'POST /api/start', '/api/stop', '/api/close' and '/api/deactivate'.
public struct PhoneProjectRequest: Codable, Hashable, Sendable {
    public var project: Project.ID

    public init(project: Project.ID) { self.project = project }
}

/// Body of 'POST /api/rename'.
public struct PhoneRenameRequest: Codable, Hashable, Sendable {
    public var project: Project.ID
    public var name: String

    public init(project: Project.ID, name: String) {
        self.project = project
        self.name = name
    }
}

/// Body of 'POST /api/janitor/open' and '/api/janitor/close'.
public struct PhoneJanitorOpenRequest: Codable, Hashable, Sendable {
    public var issue: String

    public init(issue: String) { self.issue = issue }
}

/// Answer to 'GET /api/push/key': the public VAPID key.
public struct PhonePushKey: Codable, Hashable, Sendable {
    public var key: String

    public init(key: String) { self.key = key }
}

/// Answer to 'GET /api/file': the fields of its kind only, so a folder is `{path, kind}`.
public struct PhoneFileReply: Encodable, Sendable {
    public let path: String
    public let kind: FileKind
    public let text: String?
    public let version: String?
    public let editable: Bool?
    public let pages: Int?

    public init(path: String, content: ProjectFiles.FileContent, pages: Int? = nil) {
        (self.path, kind, text, version, self.pages) = (path, content.kind, content.text, content.version, pages)
        editable = content.text == nil ? nil : content.editable
    }
}

/// Body of 'POST /api/file/save'.
public struct PhoneFileSaveRequest: Codable, Hashable, Sendable {
    public var project: Project.ID
    public var path: String
    public var text: String
    public var version: String
    public var force: Bool

    public init(project: Project.ID, path: String, text: String, version: String, force: Bool) {
        (self.project, self.path, self.text, self.version, self.force) = (project, path, text, version, force)
    }
}

/// Answer to a save that wrote the file.
public struct PhoneFileSaved: Codable, Sendable {
    public var version: String

    public init(version: String) { self.version = version }
}

/// Answer 409 to a save of a file that changed since it was read (KTD7).
public struct PhoneFileConflict: Codable, Sendable {
    public var error = "Het bestand is veranderd"
    public var changed = true

    public init() {}
}
