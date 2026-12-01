import Foundation

/// One issue as `janitor list --json` prints it.
public struct JanitorIssue: Codable, Equatable, Sendable, Identifiable {
    /// The number as Janitor shows it, with leading zeros.
    public var id: String
    public var project: String
    public var source: String
    public var status: String
    /// When the issue last changed, as the index of Janitor has it.
    public var updated: String
    public var subject: String
    /// The folder of the project, or empty when Janitor does not know the project.
    public var path: String
    public var pathExists: Bool
    /// Only filled for an issue of the source `security`.
    public var severity: String
    public var findingPath: String

    private enum CodingKeys: String, CodingKey {
        case id, project, source, status, updated, subject, path, severity
        case pathExists = "path_exists", findingPath = "finding_path"
    }

    /// The order of the severities; an unknown one comes last.
    private static let severities = ["critical", "high", "medium", "low"]

    public init(id: String, project: String = "", source: String = "", status: String = "", updated: String = "",
                subject: String = "", path: String = "", pathExists: Bool = false, severity: String = "",
                findingPath: String = "") {
        (self.id, self.project, self.source, self.status, self.updated) = (id, project, source, status, updated)
        (self.subject, self.path, self.pathExists) = (subject, path, pathExists)
        (self.severity, self.findingPath) = (severity, findingPath)
    }

    /// Only the number is required; every other missing field is empty.
    public init(from decoder: any Decoder) throws {
        let fields = try decoder.container(keyedBy: CodingKeys.self)
        func text(_ key: CodingKeys) throws -> String { try fields.decodeIfPresent(String.self, forKey: key) ?? "" }
        self.init(id: try fields.decode(String.self, forKey: .id), project: try text(.project), source: try text(.source),
                  status: try text(.status), updated: try text(.updated), subject: try text(.subject),
                  path: try text(.path), pathExists: try fields.decodeIfPresent(Bool.self, forKey: .pathExists) ?? false,
                  severity: try text(.severity), findingPath: try text(.findingPath))
    }

    /// The issues in the output of `janitor list --json`.
    public static func decodeList(_ output: String) throws -> [JanitorIssue] {
        try JSONDecoder().decode([JanitorIssue].self, from: Data(output.utf8))
    }

    /// Whether the issue belongs in the group 'Security'; every other source belongs in 'Fouten'.
    public var isSecurity: Bool { source == "security" }

    /// The subject on one line, without its `[ERROR] <project>:`, `[security] <severity>:` or `[backup] <severity>:`.
    public var shortDescription: String {
        let line = subject.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        guard let prefix = line.range(of: #"^\[[^\]\s]+\] [^:\s]+:"#, options: .regularExpression) else { return line }
        return line[prefix.upperBound...].trimmingCharacters(in: .whitespaces)
    }

    /// The two groups of the list: the errors with the last updated first, the security issues with the
    /// highest severity first and within one severity the last updated first.
    public static func groups(_ issues: [JanitorIssue]) -> (errors: [JanitorIssue], security: [JanitorIssue]) {
        // The dates of Janitor are ISO 8601, so they sort as text.
        let newestFirst = issues.sorted { $0.updated > $1.updated }
        func rank(_ issue: JanitorIssue) -> Int { severities.firstIndex(of: issue.severity) ?? severities.count }
        // The sort is stable, so the last updated stays first within one severity.
        return (newestFirst.filter { !$0.isSecurity }, newestFirst.filter(\.isSecurity).sorted { rank($0) < rank($1) })
    }
}
