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

    /// The name after the number on the Janitor page: for a finding the last two parts of its path, else the project.
    public var place: String {
        isSecurity && !findingPath.isEmpty ? findingPath.split(separator: "/").suffix(2).joined(separator: "/") : project
    }

    /// The subject on one line, without its `[ERROR] <project>:`, `[security] <severity>:` or `[backup] <severity>:`.
    public var shortDescription: String {
        let line = subject.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        guard let prefix = line.range(of: #"^\[[^\]\s]+\] [^:\s]+:"#, options: .regularExpression) else { return line }
        return line[prefix.upperBound...].trimmingCharacters(in: .whitespaces)
    }

    /// The two groups of the list, each with the lowest number first.
    public static func groups(_ issues: [JanitorIssue]) -> (errors: [JanitorIssue], security: [JanitorIssue]) {
        // The numbers have leading zeros of no fixed length, so they sort as numbers; one that is no number comes last.
        let byNumber = issues.sorted { (Int($0.id) ?? .max, $0.id) < (Int($1.id) ?? .max, $1.id) }
        return (byNumber.filter { !$0.isSecurity }, byNumber.filter(\.isSecurity))
    }
}
