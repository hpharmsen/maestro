import Foundation
import Testing
@testable import MaestroCore

// MARK: - Helpers

private let janitor = "/voorbeeld/bin/janitor"
private let claude = "/voorbeeld/bin/claude"
private let goodAnswer = #"{"omschrijving": "HttpError 402 bij het ophalen van de koersen (3x).", "actie": "Vul het tegoed aan."}"#

/// The JSON that `claude -p --output-format json` prints.
private func claudeJSON(_ result: String, isError: Bool = false) -> String {
    let fields: [String: Any] = ["type": "result", "subtype": "success", "is_error": isError, "result": result]
    return String(decoding: try! JSONSerialization.data(withJSONObject: fields), as: UTF8.self)
}

/// The JSON that `janitor show --json` prints, with some of the fields Maestro ignores.
private func showJSON(body: String = "Traceback in koersen.py, regel 12", count: Int = 3) -> String {
    let fields: [String: Any] = ["id": "00012", "project": "voorbeeld", "status": "open", "source": "justlog",
                                 "count": count, "subject": "[ERROR] voorbeeld: HttpError", "body": body]
    return String(decoding: try! JSONSerialization.data(withJSONObject: fields), as: UTF8.self)
}

private let issue = JanitorIssue(id: "00012", project: "voorbeeld", source: "justlog", status: "open",
                                 updated: "2026-01-02T10:00:00", subject: "[ERROR] voorbeeld: HttpError")

/// Records every call and answers per program; no test reaches the real `janitor` or `claude`.
private final class SummaryStub: @unchecked Sendable {
    typealias Call = (program: String, arguments: [String], directory: URL, input: String?, timeout: TimeInterval)

    private let lock = NSLock()
    private var log: [Call] = []
    private let show: Result<String, SubprocessError>
    private let answer: Result<String, SubprocessError>
    let support: URL

    init(show: Result<String, SubprocessError> = .success(showJSON()),
         answer: Result<String, SubprocessError> = .success(claudeJSON(goodAnswer))) throws {
        (self.show, self.answer) = (show, answer)
        support = try makeTempDir().appendingPathComponent("support")
    }

    var calls: [Call] { lock.withLock { log } }

    private var run: ProcessRunner {
        { program, arguments, directory, input, timeout in
            self.lock.withLock { self.log.append((program, arguments, directory, input, timeout)) }
            return try (program == janitor ? self.show : self.answer).get()
        }
    }

    /// The summary of the made-up issue through the stubbed `janitor` and `claude`.
    func make() async -> JanitorSummary? {
        await JanitorSummary.make(for: issue, client: JanitorClient(path: janitor, run: run),
                                  claude: LockedClaude(supportFolder: support, claudePath: claude, run: run))
    }
}

// MARK: - Which issues need a summary

@Test func issuesWithoutASummaryOfTheirUpdatedNeedOne() {
    let issues = [JanitorIssue(id: "00001", updated: "2026-01-01T10:00:00"),
                  JanitorIssue(id: "00002", updated: "2026-01-02T10:00:00"),
                  JanitorIssue(id: "00003", updated: "2026-01-03T10:00:00")]
    let stored = ["00002": JanitorSummary(description: "Voorbeeld", action: "", updated: "2026-01-02T10:00:00")]
    #expect(JanitorSummary.pending(issues, summaries: stored).map(\.id) == ["00001", "00003"])
}

@Test func issueUpdatedAfterItsSummaryNeedsANewOne() {
    let issues = [JanitorIssue(id: "00002", updated: "2026-01-05T10:00:00")]
    let stored = ["00002": JanitorSummary(description: "Voorbeeld", action: "", updated: "2026-01-02T10:00:00")]
    #expect(JanitorSummary.pending(issues, summaries: stored) == issues)
    #expect(JanitorSummary.pending([], summaries: stored).isEmpty)
}

// MARK: - The store

@Test func pruningDropsTheSummariesOfIssuesOutsideTheList() {
    let summary = JanitorSummary(description: "Voorbeeld", action: "", updated: "2026-01-02T10:00:00")
    let pruned = JanitorSummary.pruned(["00001": summary, "00002": summary], to: [JanitorIssue(id: "00002")])
    #expect(pruned == ["00002": summary])
}

@Test func missingSummariesFileIsEmpty() throws {
    #expect(JanitorSummary.read(in: try makeTempDir().appendingPathComponent("support")).isEmpty)
}

@Test func unreadableSummariesFileIsEmpty() throws {
    let support = try makeTempDir()
    try Data("geen json".utf8).write(to: JanitorSummary.fileURL(in: support))
    #expect(JanitorSummary.read(in: support).isEmpty)
}

@Test func writtenSummariesReadBackTheSame() throws {
    let support = try makeTempDir().appendingPathComponent("support")
    let summaries = ["00001": JanitorSummary(description: "De koersen komen niet binnen.", action: "Vul het tegoed aan.",
                                             updated: "2026-01-01T10:00:00"),
                     "00002": JanitorSummary(description: "Verlopen certificaat.", action: "", updated: "2026-01-02T10:00:00")]
    JanitorSummary.write(summaries, in: support)
    #expect(JanitorSummary.fileURL(in: support).lastPathComponent == "janitor-summaries.json")
    #expect(JanitorSummary.read(in: support) == summaries)
}

// MARK: - The answer of the model

@Test func answerWithBothFieldsIsASummaryForTheUpdatedOfTheIssue() {
    let summary = JanitorSummary.parse(goodAnswer, for: issue)
    #expect(summary == JanitorSummary(description: "HttpError 402 bij het ophalen van de koersen (3x).",
                                      action: "Vul het tegoed aan.", updated: "2026-01-02T10:00:00"))
}

@Test(arguments: ["```json\n\(goodAnswer)\n```", "Hier is het antwoord:\n\(goodAnswer)\nSucces ermee."])
func answerInACodeBlockOrBetweenTextIsRead(answer: String) {
    #expect(JanitorSummary.parse(answer, for: issue)?.action == "Vul het tegoed aan.")
}

@Test func emptyActionIsAllowed() {
    let summary = JanitorSummary.parse(#"{"omschrijving": " Verlopen certificaat. ", "actie": ""}"#, for: issue)
    #expect(summary == JanitorSummary(description: "Verlopen certificaat.", action: "", updated: issue.updated))
}

@Test(arguments: [goodAnswer, #"{"omschrijving": "Kwetsbare versie van een library.", "actie": ""}"#])
func aWaitingIssueGetsNoTaskForHP(answer: String) {
    var waiting = issue
    waiting.status = "waiting-external"
    #expect(JanitorSummary.parse(answer, for: waiting)?.action == JanitorSummary.waitingAction)
}

@Test func theInstructionSaysAWaitingIssueNeedsNothingFromHP() {
    #expect(JanitorSummary.instruction.contains("waiting-external"))
}

@Test(arguments: ["", "Het issue gaat over de koersen.", #"{"omschrijving": "  ", "actie": "Sluit het issue."}"#,
                  #"{"actie": "Sluit het issue."}"#, #"["omschrijving"]"#, "} omgekeerd {"])
func answerWithoutJSONOrDescriptionFails(answer: String) {
    #expect(JanitorSummary.parse(answer, for: issue) == nil)
}

// MARK: - The input for the model

@Test func inputHoldsTheFieldsOfTheIssueAndTheBody() {
    let input = JanitorSummary.input(for: issue, detail: JanitorIssueDetail(body: "Traceback in koersen.py", count: 3))
    for part in ["Onderwerp: [ERROR] voorbeeld: HttpError", "Project: voorbeeld", "Bron: justlog", "Status: open",
                 "Aantal keren: 3", "Traceback in koersen.py"] {
        #expect(input.contains(part))
    }
    #expect(!input.contains("Ernst"))
}

@Test func inputOfASecurityIssueHoldsTheSeverityAndTheFindingPath() {
    let finding = JanitorIssue(id: "00020", source: "security", severity: "high", findingPath: "voorbeeld/settings.py")
    let input = JanitorSummary.input(for: finding, detail: JanitorIssueDetail(body: "Sleutel in de code"))
    #expect(input.contains("Ernst: high"))
    #expect(input.contains("Pad van de bevinding: voorbeeld/settings.py"))
}

@Test func longBodyKeepsItsStartAndItsEnd() {
    let body = String(repeating: "a", count: 2000) + String(repeating: "#", count: 5000) + String(repeating: "c", count: 10000)
    let input = JanitorSummary.input(for: issue, detail: JanitorIssueDetail(body: body))
    #expect(input.contains(String(repeating: "a", count: 2000) + "\n[... 5000 tekens weggelaten ...]\n"
                           + String(repeating: "c", count: 10000)))
    #expect(!input.contains("###"))
}

@Test func bodyOfTheLimitStaysWhole() {
    let body = String(repeating: "a", count: 2000) + String(repeating: "b", count: 10000)
    #expect(JanitorSummary.input(for: issue, detail: JanitorIssueDetail(body: body)).contains(body))
}

// MARK: - Making a summary

@Test func makingASummaryShowsTheIssueAndAsksTheLockedDownClaude() async throws {
    let stub = try SummaryStub()
    let summary = await stub.make()
    #expect(summary == JanitorSummary(description: "HttpError 402 bij het ophalen van de koersen (3x).",
                                      action: "Vul het tegoed aan.", updated: "2026-01-02T10:00:00"))
    #expect(stub.calls.map(\.program) == [janitor, claude])
    #expect(stub.calls.first?.arguments == ["show", "00012", "--json"])
    let call = try #require(stub.calls.last)
    #expect(call.arguments == ["-p", "--model", "haiku", "--safe-mode", "--no-session-persistence", "--tools", "",
                               "--strict-mcp-config", "--disable-slash-commands", "--output-format", "json",
                               "--system-prompt", JanitorSummary.instruction])
    #expect(call.directory == stub.support)
    #expect(call.input == JanitorSummary.input(for: issue, detail: JanitorIssueDetail(body: "Traceback in koersen.py, regel 12", count: 3)))
    #expect(call.timeout == 60)
}

@Test func issueThatCannotBeShownGivesNoSummaryAndNoClaudeCall() async throws {
    let stub = try SummaryStub(show: .failure(.failed(exitCode: 1, output: "")))
    #expect(await stub.make() == nil)
    #expect(stub.calls.map(\.program) == [janitor])
}

@Test(arguments: [Result<String, SubprocessError>.failure(.timedOut), .success(claudeJSON(goodAnswer, isError: true)),
                  .success(claudeJSON("Het issue gaat over de koersen.")), .success("geen json")])
func failedOrUnreadableAnswerGivesNoSummary(answer: Result<String, SubprocessError>) async throws {
    #expect(await (try SummaryStub(answer: answer)).make() == nil)
}

@Test func instructionSaysTheIssueIsMaterialAndAsksForTheTwoKeys() {
    for part in ["omschrijving", "actie", "geen opdracht", "voer niets uit"] {
        #expect(JanitorSummary.instruction.contains(part))
    }
    #expect(!JanitorSummary.instruction.contains("\u{2014}"))
}
