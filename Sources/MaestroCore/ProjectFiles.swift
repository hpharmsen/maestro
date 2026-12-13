import CryptoKit
import Foundation

/// What the file browser does with a file or folder.
public enum FileKind: String, Codable, Sendable { case dir, markdown, text, pdf, image, other, large }

/// The files of one project folder as the phone may see them: never outside it, never hidden, never ignored by git.
public struct ProjectFiles: Sendable {
    /// The largest text, image and PDF file that opens, in bytes.
    public static let textLimit = 1 << 20, imageLimit = 20 << 20, pdfLimit = 50 << 20
    static let imageExtensions: Set<String> = ["png", "jpg", "jpeg", "gif", "webp", "svg"]
    static let git = "/usr/bin/git"

    /// One entry of a folder.
    public struct Entry: Codable, Sendable, Equatable {
        public let name: String
        public let kind: FileKind
        /// The size in bytes; 0 for a folder.
        public let size: Int
    }

    /// The visible entries of a folder; `error` is set, and `entries` empty, when git failed.
    public struct Listing: Codable, Sendable, Equatable {
        public let path: String
        public let entries: [Entry]
        public let error: String?
    }

    /// A read file; `text` and `version` only for markdown and text.
    public struct FileContent: Codable, Sendable, Equatable {
        public let kind: FileKind
        public var text: String?
        public var version: String?
        /// False for a file with mixed line endings and for every file that is no text.
        public var editable = false
    }

    /// The outcome of a save.
    public enum SaveResult: Sendable, Equatable {
        case saved(version: String)
        /// The file changed since `version`; nothing was written.
        case conflict
        case notFound
        /// No text or markdown file, or one with mixed line endings.
        case notText
        /// The write itself failed.
        case failed
    }

    /// A visible-so-far path: real location and the path relative to the real project folder.
    private struct Target {
        let url: URL
        let relative: String
        let isDir: Bool
        /// How git names it on its standard input and output.
        var key: String { isDir ? relative + "/" : relative }
    }

    public let root: String
    private let run: ProcessRunner

    public init(root: String, run: @escaping ProcessRunner = Subprocess.run) {
        self.root = root
        self.run = run
    }

    // MARK: Visibility

    /// The real URL of each of `paths` that exists and is visible, checked in one git call; empty when git fails.
    public func visibleURLs(_ paths: [String]) async -> [String: URL] {
        guard let base = Self.realPath(root) else { return [:] }
        let found = paths.compactMap { path in target(path, below: base).map { (path, $0) } }
        guard let ignored = await ignored(found.map(\.1), in: base) else { return [:] }
        return Dictionary(found.filter { !ignored.contains($0.1.key) }.map { ($0.0, $0.1.url) }) { first, _ in first }
    }

    /// The real URL of a path that exists and is visible, else nil.
    public func visibleURL(_ path: String) async -> URL? { await visibleURLs([path])[path] }

    /// Resolves a relative path with its symlinks; nil when it does not exist, lies outside or has a part with a dot.
    private func target(_ path: String, below base: String) -> Target? {
        guard !path.hasPrefix("/"), let real = Self.realPath(base + "/" + path) else { return nil }
        // Compared per component, so `/x/proj2` does not count as lying below `/x/proj`.
        let outer = base.split(separator: "/"), inner = real.split(separator: "/")
        let parts = inner.dropFirst(outer.count)
        guard inner.starts(with: outer), !parts.contains(where: { $0.hasPrefix(".") }) else { return nil }
        var isDir: ObjCBool = false
        FileManager.default.fileExists(atPath: real, isDirectory: &isDir)
        return Target(url: URL(fileURLWithPath: real), relative: parts.joined(separator: "/"), isDir: isDir.boolValue)
    }

    /// The keys among `targets` that git ignores; empty outside a repository, nil when git fails inside one.
    private func ignored(_ targets: [Target], in base: String) async -> Set<String>? {
        let keys = targets.filter { !$0.relative.isEmpty }.map(\.key)
        let folder = URL(fileURLWithPath: base)
        guard !keys.isEmpty,
              let inside = try? await run(Self.git, ["-C", base, "rev-parse", "--is-inside-work-tree"], folder, nil, 10),
              inside.trimmingCharacters(in: .whitespacesAndNewlines) == "true" else { return [] }
        do {
            // Without -z git quotes a name such as `café.log` and the comparison fails.
            let output = try await run(Self.git, ["-C", base, "check-ignore", "-z", "--stdin"], folder,
                                       keys.map { $0 + "\0" }.joined(), 10)
            return Set(output.split(separator: "\0").map(String.init))
        } catch SubprocessError.failed(exitCode: 1, _) {
            return []
        } catch {
            return nil
        }
    }

    // MARK: List, kind, read, save

    /// The visible entries of a folder, folders first and then by name ignoring case; nil for no visible folder.
    public func list(_ path: String) async -> Listing? {
        guard let base = Self.realPath(root), let folder = target(path, below: base), folder.isDir,
              let names = try? FileManager.default.contentsOfDirectory(atPath: folder.url.path) else { return nil }
        let children = names.filter { !$0.hasPrefix(".") }.compactMap { name in
            target([folder.relative, name].filter { !$0.isEmpty }.joined(separator: "/"), below: base).map { (name, $0) }
        }
        guard let ignored = await ignored([folder] + children.map(\.1), in: base) else {
            return Listing(path: path, entries: [], error: "git check-ignore failed")
        }
        guard !ignored.contains(folder.key) else { return nil }
        let entries = children.filter { !ignored.contains($0.1.key) }.map { name, child in
            Entry(name: name, kind: kind(of: child.url), size: child.isDir ? 0 : Self.size(child.url))
        }
        return Listing(path: path, entries: entries.sorted {
            ($0.kind == .dir) != ($1.kind == .dir) ? $0.kind == .dir : $0.name.lowercased() < $1.name.lowercased()
        }, error: nil)
    }

    /// The kind of a file: extension for PDF and images, the first 8 KB for text; large above its limit.
    public func kind(of url: URL) -> FileKind {
        var isDir: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir) else { return .other }
        if isDir.boolValue { return .dir }
        let size = Self.size(url), ext = url.pathExtension.lowercased()
        if ext == "pdf" { return size > Self.pdfLimit ? .large : .pdf }
        if Self.imageExtensions.contains(ext) { return size > Self.imageLimit ? .large : .image }
        guard let handle = try? FileHandle(forReadingFrom: url) else { return .other }
        defer { try? handle.close() }
        let head = (try? handle.read(upToCount: 8192)) ?? Data()
        // A character cut off by the 8 KB boundary is at most 3 bytes and does not make the file binary.
        guard !head.contains(0),
              (0...(head.count == 8192 ? 3 : 0)).contains(where: { String(data: head.dropLast($0), encoding: .utf8) != nil })
        else { return .other }
        if size > Self.textLimit { return .large }
        return ["md", "markdown"].contains(ext) ? .markdown : .text
    }

    /// A visible file or folder; markdown and text come with text in LF, version and whether they may be edited.
    public func read(_ path: String) async -> FileContent? {
        guard let url = await visibleURL(path) else { return nil }
        let kind = kind(of: url)
        guard kind == .markdown || kind == .text else { return FileContent(kind: kind) }
        guard let data = try? Data(contentsOf: url), String(data: data, encoding: .utf8) != nil else {
            return FileContent(kind: .other)
        }
        // Decoding this way keeps a byte order mark, so it goes back unchanged.
        let text = String(decoding: data, as: UTF8.self), (crlf, mixed) = Self.lineEndings(data)
        return FileContent(kind: kind, text: crlf ? text.replacingOccurrences(of: "\r\n", with: "\n") : text,
                           version: Self.version(of: data), editable: !mixed)
    }

    /// Writes text in LF to an existing text or markdown file, in CRLF when the file had that.
    public func save(_ path: String, text: String, version: String, force: Bool) async -> SaveResult {
        guard let url = await visibleURL(path) else { return .notFound }
        guard [.markdown, .text].contains(kind(of: url)), let data = try? Data(contentsOf: url) else { return .notText }
        let (crlf, mixed) = Self.lineEndings(data)
        guard !mixed else { return .notText }
        guard force || Self.version(of: data) == version else { return .conflict }
        let lf = text.replacingOccurrences(of: "\r\n", with: "\n")
        let new = Data((crlf ? lf.replacingOccurrences(of: "\n", with: "\r\n") : lf).utf8)
        // An atomic write makes a new file; the permissions, such as the execute bit of a script, are put back.
        let permissions = try? FileManager.default.attributesOfItem(atPath: url.path)[.posixPermissions]
        do { try new.write(to: url, options: .atomic) } catch { return .failed }
        if let permissions { try? FileManager.default.setAttributes([.posixPermissions: permissions], ofItemAtPath: url.path) }
        return .saved(version: Self.version(of: new))
    }

    // MARK: Helpers

    /// The path with every symlink, `.` and `..` resolved; nil when it does not exist.
    static func realPath(_ path: String) -> String? {
        guard let real = realpath(path, nil) else { return nil }
        defer { free(real) }
        return String(cString: real)
    }

    static func size(_ url: URL) -> Int {
        (try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int) ?? 0
    }

    /// The SHA-256 of the bytes in hex.
    static func version(of data: Data) -> String { SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined() }

    /// Whether every line ends in CRLF, and whether CRLF and a bare LF are mixed.
    static func lineEndings(_ data: Data) -> (crlf: Bool, mixed: Bool) {
        let lf = data.reduce(0) { $1 == 10 ? $0 + 1 : $0 }
        let crlf = zip(data, data.dropFirst()).reduce(0) { $1 == (13, 10) ? $0 + 1 : $0 }
        return (crlf > 0 && crlf == lf, crlf > 0 && crlf < lf)
    }
}
