import Foundation
import Testing
@testable import MaestroCore

// MARK: - Helpers

private let janitor = "/voorbeeld/bin/janitor"

/// Records every call and gives a fixed answer or throws; no test reaches the real `janitor`.
private final class JanitorStub: @unchecked Sendable {
    typealias Call = (program: String, arguments: [String], input: String?, timeout: TimeInterval)

    private let lock = NSLock()
    private var log: [Call] = []
    private let answer: Result<String, any Error>

    init(_ answer: Result<String, any Error>) { self.answer = answer }

    var calls: [Call] { lock.withLock { log } }
    var client: JanitorClient {
        JanitorClient(path: janitor) { program, arguments, _, input, timeout in
            self.lock.withLock { self.log.append((program, arguments, input, timeout)) }
            return try self.answer.get()
        }
    }
}

/// The JSON that `janitor close --json` prints.
private func closeJSON(closed: Bool = true, error: String = "", mail: String = "trashed", warning: String = "") -> String {
    let fields: [String: Any] = ["id": "00012", "closed": closed, "error": error, "mail": mail, "warning": warning]
    return String(decoding: try! JSONSerialization.data(withJSONObject: fields), as: UTF8.self)
}

private let oneIssue = "[{\"id\": \"00012\", \"project\": \"voorbeeld\", \"source\": \"justlog\", \"status\": \"open\", "
    + "\"updated\": \"2026-01-02T10:00:00\", \"subject\": \"[ERROR] voorbeeld: HttpError\"}]"

/// The message of the error that `list` throws with this answer.
private func listError(_ answer: Result<String, any Error>) async -> String? {
    do {
        _ = try await JanitorStub(answer).client.list()
        return nil
    } catch {
        return (error as? JanitorError)?.message
    }
}

// MARK: - The list

@Test func listCallsListJSONWithThePathAndATimeout() async throws {
    let stub = JanitorStub(.success(oneIssue))
    let issues = try await stub.client.list()
    #expect(issues.map(\.id) == ["00012"])
    #expect(stub.calls.count == 1)
    #expect(stub.calls.first?.program == janitor)
    #expect(stub.calls.first?.arguments == ["list", "--json"])
    #expect(stub.calls.first?.input == nil)
    #expect(stub.calls.first?.timeout == 15)
}

@Test func emptyListIsNoError() async throws {
    #expect(try await JanitorStub(.success("[]\n")).client.list() == [])
}

@Test func listThatIsNoJSONThrowsAReadableLine() async {
    let message = await listError(.success("Voorbeeld van uitvoer die geen JSON is"))
    #expect(message == "janitor gaf geen leesbare lijst")
}

@Test func failedListThrowsALineWithTheExitCode() async {
    let message = await listError(.failure(SubprocessError.failed(exitCode: 2, output: "")))
    #expect(message == "janitor list mislukte (exit-code 2)")
}

@Test func listThatTimesOutThrowsAReadableLine() async {
    let message = await listError(.failure(SubprocessError.timedOut))
    #expect(message == "janitor reageerde niet op tijd")
}

@Test func listThatCannotStartThrowsAReadableLine() async {
    let message = await listError(.failure(SubprocessError.launchFailed("bestaat niet")))
    #expect(message == "janitor kon niet starten: bestaat niet")
}

@Test func errorMessageIsTheLocalizedDescription() {
    #expect(JanitorError(message: "janitor ontbreekt").localizedDescription == "janitor ontbreekt")
    #expect(!JanitorError(message: "een\ntwee").message.contains("\n"))
}

// MARK: - Closing

@Test func closeCallsCloseJSONWithTheNumberAndATimeout() async {
    let stub = JanitorStub(.success(closeJSON()))
    let result = await stub.client.close("00012")
    #expect(result == JanitorCloseResult(id: "00012", closed: true, mail: "trashed"))
    #expect(stub.calls.count == 1)
    #expect(stub.calls.first?.program == janitor)
    #expect(stub.calls.first?.arguments == ["close", "--json", "00012"])
    #expect(stub.calls.first?.timeout == 30)
}

@Test func closeWithFailedMailIsClosedWithTheWarning() async {
    let stub = JanitorStub(.success(closeJSON(mail: "failed", warning: "token verlopen")))
    let result = await stub.client.close("00012")
    #expect(result.closed)
    #expect(result.error == "")
    #expect(result.mail == "failed")
    #expect(result.warning == "token verlopen")
}

@Test func closeWithExitCodeAndJSONIsNotClosedWithTheErrorOfTheCLI() async {
    let output = closeJSON(closed: false, error: "issue 00012 bestaat niet", mail: "none")
    let result = await JanitorStub(.failure(SubprocessError.failed(exitCode: 1, output: output))).client.close("00012")
    #expect(!result.closed)
    #expect(result.error == "issue 00012 bestaat niet")
    #expect(result.warning == "")
}

@Test(arguments: ["", "Voorbeeld van uitvoer die geen JSON is"])
func closeWithExitCodeAndNoJSONGivesAFixedLine(output: String) async {
    let result = await JanitorStub(.failure(SubprocessError.failed(exitCode: 3, output: output))).client.close("00012")
    #expect(result == JanitorCloseResult(id: "00012", closed: false, error: "janitor close mislukte (exit-code 3)"))
}

@Test func closeThatIsNotClosedWithoutAReasonGetsAFixedLine() async {
    let output = closeJSON(closed: false, mail: "none")
    let result = await JanitorStub(.failure(SubprocessError.failed(exitCode: 1, output: output))).client.close("00012")
    #expect(!result.closed)
    #expect(result.error == "janitor close mislukte (exit-code 1)")
}

@Test func closeWithExitCodeZeroAndNoJSONIsNotClosed() async {
    let result = await JanitorStub(.success("Voorbeeld van uitvoer die geen JSON is")).client.close("00012")
    #expect(result == JanitorCloseResult(id: "00012", closed: false, error: "janitor gaf geen leesbaar antwoord"))
}

@Test func closeThatTimesOutIsNotClosedWithAReadableLine() async {
    let result = await JanitorStub(.failure(SubprocessError.timedOut)).client.close("00012")
    #expect(result == JanitorCloseResult(id: "00012", closed: false, error: "janitor reageerde niet op tijd"))
}

// MARK: - Showing one issue

@Test func showCallsShowJSONWithTheNumberAndReadsBodyAndCount() async {
    let output = "{\"id\": \"00012\", \"project\": \"voorbeeld\", \"status\": \"open\", \"source\": \"justlog\", "
        + "\"count\": 3, \"subject\": \"[ERROR] voorbeeld: HttpError\", \"body\": \"Traceback in koersen.py\"}"
    let stub = JanitorStub(.success(output))
    #expect(await stub.client.show("00012") == JanitorIssueDetail(body: "Traceback in koersen.py", count: 3))
    #expect(stub.calls.count == 1)
    #expect(stub.calls.first?.program == janitor)
    #expect(stub.calls.first?.arguments == ["show", "00012", "--json"])
    #expect(stub.calls.first?.timeout == 15)
}

@Test func showWithoutACountCountsOne() async {
    #expect(await JanitorStub(.success("{\"body\": \"Traceback\"}")).client.show("00012") == JanitorIssueDetail(body: "Traceback"))
}

@Test func showThatFailsOrIsUnreadableGivesNoIssue() async {
    let answers: [Result<String, any Error>] = [.failure(SubprocessError.failed(exitCode: 1, output: "")),
                                                .failure(SubprocessError.timedOut),
                                                .success("Voorbeeld van uitvoer die geen JSON is"), .success("{\"count\": 2}")]
    for answer in answers {
        #expect(await JanitorStub(answer).client.show("00012") == nil)
    }
}

// MARK: - The issue as HTML

@Test func htmlCallsShowHTMLWithTheNumberAndGivesTheDocument() async {
    let document = "<!DOCTYPE html><html><body><p>Traceback in koersen.py</p></body></html>"
    let stub = JanitorStub(.success(document))
    #expect(await stub.client.html("00012") == document)
    #expect(stub.calls.count == 1)
    #expect(stub.calls.first?.program == janitor)
    #expect(stub.calls.first?.arguments == ["show", "00012", "--html"])
    #expect(stub.calls.first?.timeout == 15)
}

@Test func htmlThatFailsOrIsEmptyGivesNoDocument() async {
    let answers: [Result<String, any Error>] = [.failure(SubprocessError.failed(exitCode: 1, output: "<p>onbekend</p>")),
                                                .failure(SubprocessError.timedOut), .success(""), .success(" \n")]
    for answer in answers {
        #expect(await JanitorStub(answer).client.html("00012") == nil)
    }
}

// MARK: - Finding janitor

@Test func variableGivesTheClientWithoutAShell() async throws {
    let missing = try makeTempDir().appendingPathComponent("janitor").path
    let client = try await JanitorClient.find(environment: ["MAESTRO_JANITOR": "/voorbeeld/stub/janitor"], fixedPath: missing) { _, _, _, _, _ in
        Issue.record("the shell is not needed")
        return ""
    }
    #expect(client.path == "/voorbeeld/stub/janitor")
}

@Test func janitorThatIsNowhereThrowsThatItIsMissing() async throws {
    let missing = try makeTempDir().appendingPathComponent("janitor").path
    do {
        _ = try await JanitorClient.find(environment: [:], fixedPath: missing) { _, _, _, _, _ in "" }
        Issue.record("no error")
    } catch {
        #expect((error as? JanitorError)?.message == "De janitor CLI is niet gevonden")
    }
}

@Test func fixedPathOfJanitorIsUsrLocalBin() {
    #expect(JanitorClient.defaultPath == "/usr/local/bin/janitor")
    #expect(JanitorClient.variable == "MAESTRO_JANITOR")
}
