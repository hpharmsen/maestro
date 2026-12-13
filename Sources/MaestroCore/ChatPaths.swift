import Foundation

/// Characters in the chat that point to a visible file of the project, with that file's relative path.
public struct ChatLink: Codable, Hashable, Sendable {
    public let text: String
    public let path: String

    public init(text: String, path: String) {
        self.text = text
        self.path = path
    }
}

/// Finds the paths to visible files in the messages of Claude.
public enum ChatPaths {
    /// The links in the messages of Claude, once per text, in the order they first appear.
    public static func links(in chat: [ChatMessage], files: ProjectFiles) async -> [ChatLink] {
        var seen = Set<String>()
        let texts = chat.filter { $0.sender == .claude }.flatMap { candidates(in: $0.text) }.filter { seen.insert($0).inserted }
        let roots = Set([files.root, ProjectFiles.realPath(files.root)].compactMap { $0 }).map { $0 + "/" }
        let paths = texts.map { (text: $0, path: relative(lookup($0), roots: roots)) }
        let found = await files.visibleURLs(paths.map(\.path))
        return paths.compactMap { text, path in
            found[path].flatMap { files.kind(of: $0) == .dir ? nil : ChatLink(text: text, path: path) }
        }
    }

    /// The contents of inline code, and the words outside it with a `/` or an extension, without trailing punctuation.
    static func candidates(in text: String) -> [String] {
        let code = #/`([^`\n]+)`/#
        let spans = text.matches(of: code).map { String($0.1) }
        let words = text.replacing(code, with: " ").split(whereSeparator: \.isWhitespace).map {
            String($0.reversed().drop(while: { ".,;:!?)".contains($0) }).reversed())
        }.filter { $0.contains("/") || lookup($0).contains(#/\.\w+$/#) }
        return (spans + words).filter { !$0.isEmpty && !$0.contains("://") }
    }

    /// The text without a `:12` or `:12:3` line number at the end.
    static func lookup(_ text: String) -> String { text.replacing(#/(:\d+){1,2}$/#, with: "") }

    /// An absolute path below one of `roots` made relative to it; any other path unchanged.
    static func relative(_ path: String, roots: [String]) -> String {
        roots.first(where: path.hasPrefix).map { String(path.dropFirst($0.count)) } ?? path
    }
}
