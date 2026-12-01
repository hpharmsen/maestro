import Foundation

/// Why Janitor gave no list, as one line that the window can show.
public struct JanitorError: LocalizedError, Equatable, Sendable {
    public let message: String

    public init(message: String) { self.message = message.split(whereSeparator: \.isNewline).joined(separator: " ") }

    public var errorDescription: String? { message }
}

/// What `janitor close --json` says about one issue.
public struct JanitorCloseResult: Decodable, Equatable, Sendable {
    public var id: String
    /// Whether the issue is closed now, also when it already was.
    public var closed: Bool
    /// Why closing failed, else empty.
    public var error: String
    /// `trashed`, `none` or `failed`.
    public var mail: String
    /// Why the mail could not be thrown away, else empty; the issue is closed all the same.
    public var warning: String

    private enum CodingKeys: String, CodingKey { case id, closed, error, mail, warning }

    public init(id: String, closed: Bool, error: String = "", mail: String = "", warning: String = "") {
        (self.id, self.closed, self.error, self.mail, self.warning) = (id, closed, error, mail, warning)
    }

    /// A missing field is empty, a missing `closed` is false.
    public init(from decoder: any Decoder) throws {
        let fields = try decoder.container(keyedBy: CodingKeys.self)
        func text(_ key: CodingKeys) throws -> String { try fields.decodeIfPresent(String.self, forKey: key) ?? "" }
        self.init(id: try text(.id), closed: try fields.decodeIfPresent(Bool.self, forKey: .closed) ?? false,
                  error: try text(.error), mail: try text(.mail), warning: try text(.warning))
    }
}

/// What Maestro reads of `janitor show --json`: the text of one issue and how often it came in.
public struct JanitorIssueDetail: Decodable, Equatable, Sendable {
    public var body: String
    public var count: Int

    private enum CodingKeys: String, CodingKey { case body, count }

    public init(body: String, count: Int = 1) { (self.body, self.count) = (body, count) }

    /// The body is required, a missing count is one.
    public init(from decoder: any Decoder) throws {
        let fields = try decoder.container(keyedBy: CodingKeys.self)
        self.init(body: try fields.decode(String.self, forKey: .body),
                  count: try fields.decodeIfPresent(Int.self, forKey: .count) ?? 1)
    }
}

/// Reads and closes the issues of Janitor through its CLI, never through its files.
public struct JanitorClient: Sendable {
    public static let defaultPath = "/usr/local/bin/janitor"
    /// The environment variable that points a test run to a stub instead of the real CLI.
    public static let variable = "MAESTRO_JANITOR"

    public let path: String
    private let run: ProcessRunner

    public init(path: String, run: @escaping ProcessRunner = Subprocess.run) {
        (self.path, self.run) = (path, run)
    }

    /// A client for the `janitor` of this Mac; throws a `JanitorError` when it is nowhere.
    public static func find(environment: [String: String] = ProcessInfo.processInfo.environment,
                            fixedPath: String = defaultPath,
                            run: @escaping ProcessRunner = Subprocess.run) async throws -> JanitorClient {
        guard let path = await Subprocess.path(of: "janitor", fixedPath: fixedPath, variable: variable,
                                               environment: environment, run: run) else {
            throw JanitorError(message: "De janitor CLI is niet gevonden")
        }
        return JanitorClient(path: path, run: run)
    }

    /// The open issues of all projects; throws a `JanitorError`.
    public func list() async throws -> [JanitorIssue] {
        let output: String
        do {
            output = try await call(["list", "--json"], timeout: 15)
        } catch SubprocessError.failed(let exitCode, _) {
            throw JanitorError(message: "janitor list mislukte (exit-code \(exitCode))")
        } catch {
            throw JanitorError(message: Self.message(for: error))
        }
        guard let issues = try? JanitorIssue.decodeList(output) else {
            throw JanitorError(message: "janitor gaf geen leesbare lijst")
        }
        return issues
    }

    /// The body and the count of one issue; nil when Janitor does not give it.
    public func show(_ id: String) async -> JanitorIssueDetail? {
        guard let output = try? await call(["show", id, "--json"], timeout: 15) else { return nil }
        return try? JSONDecoder().decode(JanitorIssueDetail.self, from: Data(output.utf8))
    }

    /// One issue as the HTML document of its mail; nil when Janitor does not give it.
    public func html(_ id: String) async -> String? {
        guard let output = try? await call(["show", id, "--html"], timeout: 15),
              !output.allSatisfy(\.isWhitespace) else { return nil }
        return output
    }

    /// Closes an issue; a failure is a result that is not closed, with the reason in `error`.
    public func close(_ id: String) async -> JanitorCloseResult {
        var exitCode: Int32 = 0
        var output = ""
        do {
            output = try await call(["close", "--json", id], timeout: 30)
        } catch SubprocessError.failed(let code, let printed) {
            // The CLI prints its result on standard output, also when closing failed.
            (exitCode, output) = (code, printed)
        } catch {
            return JanitorCloseResult(id: id, closed: false, error: Self.message(for: error))
        }
        let failure = "janitor close mislukte (exit-code \(exitCode))"
        guard var result = try? JSONDecoder().decode(JanitorCloseResult.self, from: Data(output.utf8)) else {
            return JanitorCloseResult(id: id, closed: false, error: exitCode == 0 ? "janitor gaf geen leesbaar antwoord" : failure)
        }
        if result.id.isEmpty { result.id = id }
        if !result.closed && result.error.isEmpty { result.error = failure }
        return result
    }

    private func call(_ arguments: [String], timeout: TimeInterval) async throws -> String {
        try await run(path, arguments, URL(fileURLWithPath: NSHomeDirectory()), nil, timeout)
    }

    /// One line for an error of the runner other than an exit code.
    private static func message(for error: any Error) -> String {
        switch error {
        case SubprocessError.timedOut: "janitor reageerde niet op tijd"
        case SubprocessError.launchFailed(let reason): "janitor kon niet starten: \(reason)"
        default: "janitor is afgebroken"
        }
    }
}
