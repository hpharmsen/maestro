import Foundation
import Testing
@testable import MaestroCore

/// A project with a fixed name and folder.
private func project(_ name: String, path: String? = nil) -> Project {
    Project(name: name, path: path ?? "/tmp/\(name)", color: "#336699")
}

/// Builds the home page from projects with a status each; every project gets one Claude pane per given id.
private func home(
    _ projects: [(Project, ProjectStatus)], panes: [Project.ID: [PaneID]] = [:], waiting: [PaneID] = []
) -> PhoneHome {
    let status = Dictionary(uniqueKeysWithValues: projects.map { ($0.0.id, $0.1) })
    return PhoneHome(projects: projects.map(\.0), status: { status[$0] ?? .inactive }, waiting: waiting) { project in
        let ids = panes[project.id] ?? []
        let entries = ids.enumerated().map { index, id in
            PhonePane(ref: PaneRef(kind: .claude, index: index), paneID: id, state: waiting.contains(id) ? .waiting : .busy)
        }
        return PhoneProject(project, state: ids.isEmpty ? .idle : .busy, gitDot: nil, panes: entries)
    }
}

@Test func eachStatusGoesToItsOwnLayerAlphabeticallyAsTheBar() {
    let delta = project("delta"), alpha = project("Alpha"), echo = project("echo"), bravo = project("bravo")
    let charlie = project("charlie"), zulu = project("zulu"), item10 = project("item10"), item9 = project("item9")
    let page = home([
        (delta, .running), (alpha, .running), (echo, .active), (bravo, .active),
        (zulu, .inactive), (charlie, .inactive), (item10, .running), (item9, .running),
    ])
    #expect(page.running.map(\.name) == ["Alpha", "delta", "item9", "item10"])
    #expect(page.active.map(\.name) == ["bravo", "echo"])
    #expect(page.inactive.map(\.name) == ["charlie", "zulu"])
    #expect(page.waiting.isEmpty)
}

@Test func sameNamesAreOrderedByFolderAsTheBar() {
    let second = project("site", path: "/b/site"), first = project("site", path: "/a/site")
    #expect(home([(second, .active), (first, .active)]).active.map(\.id) == [first.id, second.id])
}

@Test func projectWithWaitingPaneIsAmongWaitingAndInRunningLayer() {
    let alpha = project("alpha"), bravo = project("bravo"), late = PaneID(), early = PaneID(), idle = PaneID()
    let page = home(
        [(alpha, .running), (bravo, .running)],
        panes: [alpha.id: [idle, late], bravo.id: [early]], waiting: [early, late])
    #expect(page.waiting.map(\.paneID) == [early, late])
    #expect(page.waiting.map(\.projectName) == ["bravo", "alpha"])
    #expect(page.waiting[1].pane == PhonePaneRef(project: alpha.id, pane: PaneRef(kind: .claude, index: 1)))
    #expect(page.running.map(\.id) == [alpha.id, bravo.id])
}

@Test func panesCarryTheirStateInLayoutOrderForTabs() {
    let alpha = project("alpha"), first = PaneID(), second = PaneID()
    let page = home([(alpha, .running)], panes: [alpha.id: [first, second]], waiting: [second])
    #expect(page.running[0].panes.map(\.paneID) == [first, second])
    #expect(page.running[0].panes.map(\.state) == [.busy, .waiting])
}

@Test func waitingPaneThatNoListedProjectHasIsLeftOut() {
    let alpha = project("alpha")
    #expect(home([(alpha, .running)], waiting: [PaneID()]).waiting.isEmpty)
}

@Test func emptyProjectListGivesEmptyLayers() {
    let page = home([])
    #expect(page.waiting.isEmpty && page.running.isEmpty && page.active.isEmpty && page.inactive.isEmpty)
}

// MARK: JSON round trips

/// Encodes and decodes a value.
private func roundTrip<T: Codable>(_ value: T) throws -> T {
    try JSONDecoder().decode(T.self, from: JSONEncoder().encode(value))
}

private let ref = PhonePaneRef(project: UUID(), pane: PaneRef(kind: .shell, index: 2))

@Test func paneIDEncodesAsPlainString() throws {
    let id = PaneID("pane-1")
    #expect(String(decoding: try JSONEncoder().encode(id), as: UTF8.self) == #""pane-1""#)
    #expect(try roundTrip(id) == id)
    #expect(try roundTrip(PaneRef(kind: .claude, index: 1)) == PaneRef(kind: .claude, index: 1))
}

@Test func homeResponseRoundTrips() throws {
    let alpha = project("alpha"), pane = PaneID()
    var page = home([(alpha, .running), (project("bravo"), .active), (project("charlie"), .inactive)],
                    panes: [alpha.id: [pane]], waiting: [pane])
    page.running[0].gitDot = .unpushed
    page.issues = [PhoneIssue(id: "00042", project: alpha.id, place: "app/views.py", severity: "high",
                              status: "awaiting-user", updated: "14:05", description: "Een fout",
                              action: "Kijk ernaar", security: true),
                   PhoneIssue(id: "00043", project: nil, status: "waiting-external", description: "Wacht", waiting: true)]
    page.commands = [CommandButton(title: "Test", command: "/test")]
    #expect(try roundTrip(page) == page)
}

@Test func paneResponseRoundTrips() throws {
    let chat = PhonePaneView(
        pane: ref, paneID: PaneID(), ready: true,
        chat: [ChatMessage(sender: .user, text: "Hallo", time: "2026-12-08T09:15:00.000Z"),
               ChatMessage(sender: .claude, text: "Klaar", time: "2026-12-08T09:15:04.250Z")],
        choice: PhoneChoice(question: "Doorgaan?", labels: ["Ja", "Nee"], fingerprint: "abc123"))
    let screen = PhonePaneView(pane: ref, paneID: PaneID(), ready: false, screen: "$ ls\nREADME.md")
    #expect(try roundTrip(chat) == chat)
    #expect(try roundTrip(screen) == screen)
}

@Test func aChoiceSendsItsStepOnlyWhenItHasOne() throws {
    let keys = { (choice: PhoneChoice) in
        try (JSONSerialization.jsonObject(with: JSONEncoder().encode(choice)) as? [String: Any]).map { Set($0.keys) }
    }
    let single = PhoneChoice(question: "Doorgaan?", labels: ["Ja"], fingerprint: "abc")
    #expect(try keys(single) == ["question", "labels", "fingerprint", "freeText"])
    #expect(try keys(PhoneChoice(question: "Doorgaan?", labels: ["Ja"], fingerprint: "abc", step: "Vraag 1 van 2 · Pad"))
        == ["question", "labels", "fingerprint", "freeText", "step"])
}

@Test func aChoiceSendsItsTicksOnlyWhenItHasBoxes() throws {
    let json = { (choice: PhoneChoice) in try JSONSerialization.jsonObject(with: JSONEncoder().encode(choice)) as? [String: Any] }
    #expect(try json(PhoneChoice(question: "Wat?", labels: ["A"], fingerprint: "abc"))?["checked"] == nil)
    let boxes = PhoneChoice(question: "Wat?", labels: ["A", "B"], fingerprint: "abc", freeText: false, checked: [true, false])
    #expect(try json(boxes)?["checked"] as? [Bool] == [true, false])
    #expect(try roundTrip(boxes) == boxes)
}

/// The JSON body the phone sends: the pane and its id, plus `fields`.
private func body(_ fields: [String: Any]) throws -> Data {
    let pane = try JSONSerialization.jsonObject(with: JSONEncoder().encode(ref))
    return try JSONSerialization.data(withJSONObject: fields.merging(["pane": pane, "paneID": "pane-1"]) { new, _ in new })
}

@Test func aChooseRequestWithoutNextIsNoNextAndNextNeedsNoIndex() throws {
    let plain = try JSONDecoder().decode(PhoneChooseRequest.self, from: body(["fingerprint": "abc", "index": 2]))
    #expect(plain.index == 2)
    #expect(!plain.next)
    let next = try JSONDecoder().decode(PhoneChooseRequest.self, from: body(["fingerprint": "abc", "next": true]))
    #expect(next.next)
    #expect(next.index == 0)
}

@Test func aKeysRequestDecodesAKnownKeyOnly() throws {
    let down = try JSONDecoder().decode(PhoneKeysRequest.self, from: body(["key": "down"]))
    #expect(down == PhoneKeysRequest(pane: ref, paneID: PaneID("pane-1"), key: .down))
    #expect(try JSONDecoder().decode(PhoneKeysRequest.self, from: body(["key": "3"])).key == PhoneKey(rawValue: "3"))
    #expect(throws: DecodingError.self) { try JSONDecoder().decode(PhoneKeysRequest.self, from: body(["key": "ctrl-c"])) }
    #expect(throws: DecodingError.self) { try JSONDecoder().decode(PhoneKeysRequest.self, from: body(["key": ""])) }
}

@Test func aPaneViewSendsKeysOnlyWhenSet() throws {
    let json = { (view: PhonePaneView) in try JSONSerialization.jsonObject(with: JSONEncoder().encode(view)) as? [String: Any] }
    var view = PhonePaneView(pane: ref, paneID: PaneID(), ready: false, screen: "x")
    #expect(try json(view)?["keys"] == nil)
    view.keys = true
    #expect(try json(view)?["keys"] as? Bool == true)
}

@Test func chatMessageJsonHasTheSenderAndTheTimeAsInTheConversationFile() throws {
    let message = ChatMessage(sender: .user, text: "Hallo", time: "2026-12-08T09:15:00.000Z")
    let json = try JSONSerialization.jsonObject(with: JSONEncoder().encode(message)) as? [String: String]
    #expect(json == ["sender": "user", "text": "Hallo", "time": "2026-12-08T09:15:00.000Z"])
}

@Test func requestsRoundTrip() throws {
    let send = PhoneSendRequest(pane: ref, paneID: PaneID(), fingerprint: nil, text: "ja", submit: true)
    let choose = PhoneChooseRequest(pane: ref, paneID: PaneID(), fingerprint: "abc123", index: 1)
    let start = PhoneProjectRequest(project: UUID())
    let open = PhoneJanitorOpenRequest(issue: "00042")
    let key = PhonePushKey(key: "BPublicKey")
    let subscribe = PushSubscription(
        endpoint: "https://web.push.apple.com/abc", keys: .init(p256dh: "p256", auth: "secret"))
    #expect(try roundTrip(send) == send)
    #expect(try roundTrip(choose) == choose)
    #expect(try roundTrip(start) == start)
    #expect(try roundTrip(open) == open)
    #expect(try roundTrip(key) == key)
    #expect(try roundTrip(subscribe) == subscribe)
}

@Test func renameRequestDecodesTheBodyThePhoneSends() throws {
    let id = UUID()
    let json = #"{"project":"\#(id.uuidString)","name":"Nieuwe naam"}"#
    let request = try JSONDecoder().decode(PhoneRenameRequest.self, from: Data(json.utf8))
    #expect(request == PhoneRenameRequest(project: id, name: "Nieuwe naam"))
}

@Test func browserPushSubscriptionJsonDecodes() throws {
    let json = #"{"endpoint":"https://web.push.apple.com/abc","expirationTime":null,"keys":{"p256dh":"p","auth":"a"}}"#
    let subscription = try JSONDecoder().decode(PushSubscription.self, from: Data(json.utf8))
    #expect(subscription.keys.auth == "a")
}

// MARK: Files

/// The JSON object a value encodes to.
private func object(_ value: some Encodable) throws -> [String: Any] {
    try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(value)) as? [String: Any])
}

@Test func aListingSendsItsErrorOnlyWhenGitFailed() throws {
    let listing = ProjectFiles.Listing(path: "docs", entries: [.init(name: "plan.md", kind: .markdown, size: 12)], error: nil)
    let json = try object(listing)
    #expect(Set(json.keys) == ["path", "entries"])
    #expect(json["entries"] as? [[String: AnyHashable]] == [["name": "plan.md", "kind": "markdown", "size": 12]])
    #expect(try object(ProjectFiles.Listing(path: "", entries: [], error: "git faalde"))["error"] as? String == "git faalde")
}

@Test func aTextFileSendsItsTextVersionAndWhetherItIsEditable() throws {
    let content = ProjectFiles.FileContent(kind: .text, text: "hallo\n", version: "abc", editable: true)
    let json = try object(PhoneFileReply(path: "a.txt", content: content))
    #expect(json as? [String: AnyHashable] == ["path": "a.txt", "kind": "text", "text": "hallo\n", "version": "abc",
                                               "editable": true])
}

@Test func aPdfSendsItsPagesWithoutVersion() throws {
    let json = try object(PhoneFileReply(path: "a.pdf", content: ProjectFiles.FileContent(kind: .pdf), pages: 12))
    #expect(json as? [String: AnyHashable] == ["path": "a.pdf", "kind": "pdf", "pages": 12])
}

@Test func aFolderAndAnImageSendOnlyPathAndKind() throws {
    #expect(try object(PhoneFileReply(path: "docs", content: ProjectFiles.FileContent(kind: .dir))) as? [String: AnyHashable]
        == ["path": "docs", "kind": "dir"])
    #expect(try object(PhoneFileReply(path: "a.svg", content: ProjectFiles.FileContent(kind: .image)))
        as? [String: AnyHashable] == ["path": "a.svg", "kind": "image"])
}

@Test func aPaneWithLinksSendsTextAndPathOfEach() throws {
    var view = PhonePaneView(pane: ref, paneID: PaneID(), ready: true, chat: [])
    #expect(try object(view)["links"] == nil)
    view.links = [ChatLink(text: "docs/plan.md:4", path: "docs/plan.md")]
    #expect(try object(view)["links"] as? [[String: String]] == [["text": "docs/plan.md:4", "path": "docs/plan.md"]])
    #expect(try roundTrip(view) == view)
}

@Test func saveRequestAndAnswersHaveTheShapeOfTheApi() throws {
    let id = UUID()
    let json = #"{"project":"\#(id.uuidString)","path":"a.md","text":"x\n","version":"abc","force":false}"#
    let request = try JSONDecoder().decode(PhoneFileSaveRequest.self, from: Data(json.utf8))
    #expect(request == PhoneFileSaveRequest(project: id, path: "a.md", text: "x\n", version: "abc", force: false))
    #expect(try object(PhoneFileSaved(version: "def")) as? [String: String] == ["version": "def"])
    #expect(try object(PhoneFileConflict()) as? [String: AnyHashable] == ["error": "Het bestand is veranderd", "changed": true])
}

// MARK: - Tab Issue

@Test func aProjectSendsItsIssueOnlyWhenItsPaneIsShown() throws {
    let garden = project("demo-garden")
    #expect(try object(PhoneProject(garden, state: .idle, gitDot: nil, panes: [], issue: "00011"))["issue"] as? String == "00011")
    #expect(try object(PhoneProject(garden, state: .idle, gitDot: nil, panes: []))["issue"] == nil)
}

private let base = #"<base target="_blank">"#

@Test func theBaseTagComesRightAfterTheHead() {
    #expect(PhoneIssuePage.openingLinksInNewTab("<!doctype html><html><head><title>x</title></head><body></body></html>")
        == "<!doctype html><html><head>\(base)<title>x</title></head><body></body></html>")
}

@Test func aHeadWithCapitalsAndAttributesTakesTheBaseTagToo() {
    #expect(PhoneIssuePage.openingLinksInNewTab(#"<!DOCTYPE html><HTML><HEAD lang="nl"><TITLE>x</TITLE></HEAD></HTML>"#)
        == #"<!DOCTYPE html><HTML><HEAD lang="nl">\#(base)<TITLE>x</TITLE></HEAD></HTML>"#)
}

@Test func aHeaderIsNoHead() {
    #expect(PhoneIssuePage.openingLinksInNewTab("<!doctype html><body><header>x</header></body>")
        == "<!doctype html>\(base)<body><header>x</header></body>")
}

@Test func withoutHeadTheBaseTagComesAfterTheDoctypeNeverBeforeIt() {
    #expect(PhoneIssuePage.openingLinksInNewTab("<!DOCTYPE html>\n<html><body><p>x</p></body></html>")
        == "<!DOCTYPE html>\(base)\n<html><body><p>x</p></body></html>")
}

@Test func withoutHeadAndDoctypeTheBaseTagComesFirst() {
    #expect(PhoneIssuePage.openingLinksInNewTab("<p>x</p>") == "\(base)<p>x</p>")
    #expect(PhoneIssuePage.openingLinksInNewTab("") == base)
}
