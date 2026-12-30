import Foundation
import Testing
@testable import MaestroCore

// MARK: - Helpers

/// What `janitor list --json` prints for a justlog issue, a backup issue and a security issue.
private let listJSON = """
[{"id": "00012", "project": "voorbeeld", "source": "justlog", "status": "open", "updated": "2026-01-02T10:00:00",
  "subject": "[ERROR] voorbeeld: HttpError in client.py:get", "path": "/tmp/proj/voorbeeld", "path_exists": true,
  "severity": "", "finding_path": ""},
 {"id": "00013", "project": "voorbeeld", "source": "security", "status": "awaiting-user", "updated": "2026-01-03T10:00:00",
  "subject": "[backup] medium: Database x heeft geen backup", "path": "/tmp/proj/voorbeeld", "path_exists": true,
  "severity": "medium", "finding_path": ""},
 {"id": "00014", "project": "ander", "source": "security", "status": "open", "updated": "2026-01-04T10:00:00",
  "subject": "[security] high: Secret in bestand", "path": "/tmp/proj/ander", "path_exists": false,
  "severity": "high", "finding_path": "/tmp/proj/ander/instellingen.py"}]
"""

private func issue(_ id: String, source: String = "justlog", status: String = "open",
                   updated: String = "2026-01-01T10:00:00", subject: String = "", severity: String = "") -> JanitorIssue {
    JanitorIssue(id: id, project: "voorbeeld", source: source, status: status, updated: updated, subject: subject,
                 severity: severity)
}

// MARK: - Decoding

@Test func listWithThreeKindsOfIssuesDecodesEveryField() throws {
    let issues = try JanitorIssue.decodeList(listJSON)
    #expect(issues.map(\.id) == ["00012", "00013", "00014"])
    #expect(issues[0] == JanitorIssue(id: "00012", project: "voorbeeld", source: "justlog", status: "open",
                                      updated: "2026-01-02T10:00:00", subject: "[ERROR] voorbeeld: HttpError in client.py:get",
                                      path: "/tmp/proj/voorbeeld", pathExists: true))
    #expect(issues[1].source == "security")
    #expect(issues[1].status == "awaiting-user")
    #expect(issues[1].severity == "medium")
    #expect(issues[2] == JanitorIssue(id: "00014", project: "ander", source: "security", status: "open",
                                      updated: "2026-01-04T10:00:00", subject: "[security] high: Secret in bestand",
                                      path: "/tmp/proj/ander", pathExists: false, severity: "high",
                                      findingPath: "/tmp/proj/ander/instellingen.py"))
}

@Test func emptyListDecodesToNoIssues() throws {
    #expect(try JanitorIssue.decodeList("[]") == [])
}

@Test func missingFieldsAreEmptyAndUnknownFieldsAreIgnored() throws {
    let json = "[{\"id\": \"00015\", \"project\": \"voorbeeld\", \"source\": \"email\", \"status\": \"open\", "
        + "\"updated\": \"2026-01-02T10:00:00\", \"subject\": \"Vraag over voorbeeld\", \"nieuw_veld\": 3}]"
    let issues = try JanitorIssue.decodeList(json)
    #expect(issues == [JanitorIssue(id: "00015", project: "voorbeeld", source: "email", status: "open",
                                    updated: "2026-01-02T10:00:00", subject: "Vraag over voorbeeld")])
    #expect(issues.first?.path == "")
    #expect(issues.first?.pathExists == false)
    #expect(issues.first?.severity == "")
    #expect(issues.first?.findingPath == "")
}

@Test(arguments: ["", "Voorbeeld van uitvoer die geen JSON is", "{\"id\": \"00012\"}", "[{\"project\": \"voorbeeld\"}]"])
func outputThatIsNoListOfIssuesThrows(output: String) {
    #expect(throws: (any Error).self) { try JanitorIssue.decodeList(output) }
}

// MARK: - Groups and their order

@Test func securitySourceGoesToSecurityEveryOtherSourceToErrors() {
    let groups = JanitorIssue.groups([issue("1", source: "justlog"), issue("2", source: "security"),
                                      issue("3", source: "email"), issue("4", source: "onbekend")])
    #expect(groups.errors.map(\.id) == ["1", "3", "4"])
    #expect(groups.security.map(\.id) == ["2"])
}

@Test func bothGroupsAreOrderedByNumberWhateverSeverityOrLastUpdate() {
    let groups = JanitorIssue.groups([
        issue("00012", updated: "2026-01-01T10:00:00"), issue("00007", updated: "2026-01-09T10:00:00"),
        issue("00009", source: "security", updated: "2026-01-09T10:00:00", severity: "low"),
        issue("00003", source: "security", updated: "2026-01-01T10:00:00", severity: "critical"),
        issue("00010", source: "security", updated: "2026-01-05T10:00:00", severity: "high"),
    ])
    #expect(groups.errors.map(\.id) == ["00007", "00012"])
    #expect(groups.security.map(\.id) == ["00003", "00009", "00010"])
}

@Test func numbersAreOrderedAsNumbersAndOneThatIsNoNumberComesLast() {
    let groups = JanitorIssue.groups([issue("100"), issue("vreemd"), issue("0099"), issue("2")])
    #expect(groups.errors.map(\.id) == ["2", "0099", "100", "vreemd"])
}

@Test func noIssuesGiveThreeEmptyGroups() {
    let groups = JanitorIssue.groups([])
    #expect(groups.errors.isEmpty)
    #expect(groups.security.isEmpty)
    #expect(groups.waiting.isEmpty)
}

@Test func waitingExternalGoesToItsOwnGroupWhateverTheSource() {
    let groups = JanitorIssue.groups([
        issue("5", source: "security", status: "waiting-external"), issue("1"), issue("2", source: "security"),
        issue("3", status: "waiting-external"), issue("4", status: "awaiting-user"),
    ])
    #expect(groups.errors.map(\.id) == ["1", "4"])
    #expect(groups.security.map(\.id) == ["2"])
    #expect(groups.waiting.map(\.id) == ["3", "5"])
}

// MARK: - The mark of the Janitor tile

@Test func onlyWaitingIssuesNeedNoAttention() {
    #expect(!JanitorIssue.needsAttention([issue("1", status: "waiting-external"),
                                          issue("2", source: "security", status: "waiting-external")]))
}

@Test func noListOrAnEmptyListNeedsNoAttention() {
    #expect(!JanitorIssue.needsAttention(nil))
    #expect(!JanitorIssue.needsAttention([]))
}

@Test(arguments: ["open", "awaiting-user", "", "onbekend"])
func anyOtherStatusNextToWaitingNeedsAttention(status: String) {
    #expect(JanitorIssue.needsAttention([issue("1", status: "waiting-external"), issue("2", status: status)]))
}

// MARK: - Last updated

/// 27 December 2026 at noon, in the time zone of the test machine.
private let now = Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 27, hour: 12))!

@Test func updatedTodayShowsTheTime() {
    #expect(issue("1", updated: "2026-12-27T15:20:00").updatedText(now: now) == "15:20")
}

@Test func updatedOnAnotherDayShowsTheDayAndTheMonth() {
    #expect(issue("1", updated: "2026-11-22T15:20:00").updatedText(now: now) == "22 nov")
}

@Test(arguments: ["", " ", "T", "T15:20", "2026-11-22", "geen datum", "2026-xx-22T15:20"])
func updatedThatIsNoDateAndTimeIsShownAsItIs(updated: String) {
    #expect(issue("1", updated: updated).updatedText(now: now) == updated)
}

// MARK: - The short description

@Test(arguments: [
    ("[ERROR] voorbeeld: HttpError in client.py:get", "HttpError in client.py:get"),
    ("[CRITICAL] voorbeeld: Database onbereikbaar", "Database onbereikbaar"),
    ("[WARNING] voorbeeld-app.nl: Trage query", "Trage query"),
    ("[security] high: Secret in bestand", "Secret in bestand"),
    ("[backup] medium: Database x heeft geen backup", "Database x heeft geen backup"),
    ("Vraag over voorbeeld", "Vraag over voorbeeld"),
    ("Re: [ERROR] voorbeeld: HttpError", "Re: [ERROR] voorbeeld: HttpError"),
    ("[ERROR] zonder dubbele punt", "[ERROR] zonder dubbele punt"),
    ("[ERROR] voorbeeld: regel een\nregel twee\r\nregel drie", "regel een regel twee regel drie"),
    ("  Vraag over voorbeeld \n", "Vraag over voorbeeld"),
    ("", ""),
    ("[ERROR] voorbeeld:", ""),
    ("[security] high: ", ""),
    ("[backup] low:", ""),
])
func shortDescriptionDropsThePrefixAndTheLineBreaks(subject: String, expected: String) {
    #expect(issue("1", subject: subject).shortDescription == expected)
}
