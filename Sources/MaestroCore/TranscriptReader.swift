import Foundation

/// The last turns of the last Claude conversation of a project.
public struct Transcript: Equatable, Sendable {
    /// A message of HP with the closing answer of Claude, if Claude answered.
    public struct Turn: Equatable, Sendable {
        public let user: String
        public let answer: String?
    }

    public let turns: [Turn]
    /// The interim summary that Claude Code wrote after the last real message.
    public let awaySummary: String?
    public let fileName: String?
    public let lastMessageUUID: String?
    /// When the last real message was written, in ISO 8601.
    public let lastMessageTimestamp: String?
    /// How many bytes of conversation files were read to get here.
    public let bytesRead: Int

    /// True when no conversation with a real message was found.
    public var isEmpty: Bool { lastMessageUUID == nil }
}

/// A message of HP or a text of Claude in the chat of a session; the phone gets it as JSON.
public struct ChatMessage: Codable, Hashable, Sendable {
    public enum Sender: String, Codable, Sendable { case user, claude }

    public let sender: Sender
    public let text: String
    /// When the message was written, in ISO 8601 as the conversation file has it.
    public let time: String

    public init(sender: Sender, text: String, time: String) {
        self.sender = sender
        self.text = text
        self.time = time
    }
}

/// The names in a conversation file of Claude Code; not a public format, so they all live here.
private enum Format {
    static let fileExtension = "jsonl"
    static let type = "type", subtype = "subtype", uuid = "uuid", timestamp = "timestamp", entrypoint = "entrypoint"
    static let message = "message", content = "content", text = "text", model = "model"
    static let isMeta = "isMeta", isCompactSummary = "isCompactSummary", isApiErrorMessage = "isApiErrorMessage"
    static let origin = "origin", kind = "kind"
    static let user = "user", assistant = "assistant", system = "system", awaySummary = "away_summary"
    static let toolResult = "tool_result", taskNotification = "task-notification", synthetic = "<synthetic>", cli = "cli"
    /// The tags of a slash command that HP gave arguments; the name tag comes first when there are none.
    static let commandMessage = "command-message", commandName = "command-name", commandArgs = "command-args"
    /// A message of HP that starts like this was written by Claude Code, not by HP.
    static let noisePrefixes = [
        "<task-notification>", "<command-name>", "<local-command-stdout>", "<local-command-caveat>",
        "<bash-input>", "<bash-stdout>", "[Request interrupted",
    ]
    /// Only a line that holds one of these is worth decoding.
    static let wanted = [pair(type, user), pair(type, assistant), pair(subtype, awaySummary)].map { Data($0.utf8) }
    /// Every tool result holds this key; those lines are big and never a message.
    static let unwanted = Data("\"sourceToolAssistantUUID\"".utf8)
    static let entrypointKey = Data("\"\(entrypoint)\":\"".utf8)
    static let cliEntrypoint = Data(pair(entrypoint, cli).utf8)

    /// A key with a string value, spelled as the files spell it: without spaces.
    private static func pair(_ key: String, _ value: String) -> String { "\"\(key)\":\"\(value)\"" }

    /// A slash command as HP typed it: the name, a space and the arguments; nil for a text that is no command.
    static func slashCommand(_ text: String) -> String? {
        guard text.hasPrefix("<\(commandMessage)>"), let name = content(of: commandName, in: text) else { return nil }
        return [name, content(of: commandArgs, in: text)].compactMap { $0 }.joined(separator: " ")
    }

    /// A line that is only the opening or closing tag of a pasted text; the closing tag carries the id too.
    private static let pasteTagLine = #"^\s*</?pasted_content id="[0-9A-Za-z]+">\s*$"#

    /// A message of HP without the tag lines around a pasted text; the pasted text itself stays.
    static func withoutPasteTags(_ text: String) -> String {
        text.components(separatedBy: "\n")
            .filter { $0.range(of: pasteTagLine, options: .regularExpression) == nil }
            .joined(separator: "\n")
    }

    /// The text between `<tag>` and `</tag>`; nil without both.
    private static func content(of tag: String, in text: String) -> String? {
        guard let open = text.range(of: "<\(tag)>"), let close = text.range(of: "</\(tag)>", range: open.upperBound..<text.endIndex) else { return nil }
        return String(text[open.upperBound..<close.lowerBound])
    }

    /// The folder of a project: its path with every character outside ASCII letters and digits as a hyphen.
    static func folderName(for path: String) -> String {
        String(path.unicodeScalars.map { $0.isASCII && $0.properties.isAlphabetic || ("0"..."9").contains($0) ? Character($0) : "-" })
    }
}

/// A line that says something: a message of HP, a text of Claude, or an interim summary.
private struct TranscriptLine {
    enum Kind { case user, assistant, awaySummary }

    let kind: Kind
    let text: String
    let uuid: String
    let timestamp: String

    /// Decodes a line only when the cheap filter passes; nil for everything that is not a real message or summary.
    init?(_ data: Data, maxCharacters: Int = TranscriptReader.maxCharacters) {
        guard Format.wanted.contains(where: { data.range(of: $0) != nil }), data.range(of: Format.unwanted) == nil,
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let uuid = json[Format.uuid] as? String, let timestamp = json[Format.timestamp] as? String else { return nil }
        let message = json[Format.message] as? [String: Any] ?? [:]
        let blocks = message[Format.content] as? [[String: Any]] ?? []
        let blockText = blocks.filter { $0[Format.type] as? String == Format.text }
            .compactMap { $0[Format.text] as? String }.joined(separator: "\n")
        let text: String
        switch (json[Format.type] as? String, json[Format.subtype] as? String) {
        case (Format.user, _):
            guard json[Format.isMeta] as? Bool != true, json[Format.isCompactSummary] as? Bool != true,
                  (json[Format.origin] as? [String: Any])?[Format.kind] as? String != Format.taskNotification,
                  !blocks.contains(where: { $0[Format.type] as? String == Format.toolResult }) else { return nil }
            kind = .user
            let raw = Format.withoutPasteTags(message[Format.content] as? String ?? blockText)
            text = Format.slashCommand(raw) ?? raw
        case (Format.assistant, _):
            guard message[Format.model] as? String != Format.synthetic, json[Format.isApiErrorMessage] as? Bool != true else { return nil }
            kind = .assistant
            text = blockText
        case (Format.system, Format.awaySummary):
            kind = .awaySummary
            text = json[Format.content] as? String ?? ""
        default:
            return nil
        }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, kind != .user || !Format.noisePrefixes.contains(where: trimmed.hasPrefix) else { return nil }
        self.text = String(trimmed.prefix(maxCharacters))
        self.uuid = uuid
        self.timestamp = timestamp
    }
}

/// Hands out the lines of a file from the last to the first, reading it in blocks from the end.
private final class ReverseLines {
    private let handle: FileHandle
    private let blockSize: UInt64
    /// The most bytes to read; the line that crosses it is never handed out.
    private let limit: Int
    private var offset: UInt64
    /// The start of a line whose beginning lies in a block that is not read yet.
    private var partial = Data()
    private var lines: [Data] = []
    private(set) var bytesRead = 0

    init?(url: URL, blockSize: Int, limit: Int = .max) {
        guard let handle = try? FileHandle(forReadingFrom: url), let end = try? handle.seekToEnd() else { return nil }
        self.handle = handle
        self.blockSize = UInt64(max(blockSize, 1))
        self.limit = limit
        offset = end
    }

    deinit { try? handle.close() }

    /// The line before the previous one, without its newline; nil at the start of the file or on a read error.
    func next() -> Data? {
        while lines.isEmpty {
            guard offset > 0 else {
                defer { partial = Data() }
                return partial.isEmpty ? nil : partial
            }
            guard bytesRead < limit else { return nil }
            let count = min(blockSize, offset, UInt64(limit - bytesRead))
            guard (try? handle.seek(toOffset: offset - count)) != nil,
                  let block = try? handle.read(upToCount: Int(count)), block.count == Int(count) else { return nil }
            offset -= count
            bytesRead += block.count
            let parts = (block + partial).split(separator: 0x0A, omittingEmptySubsequences: false)
            partial = Data(parts[0])
            lines = parts.dropFirst().filter { !$0.isEmpty }
        }
        return lines.removeLast()
    }
}

/// Reads the last conversation of a project from the files that Claude Code keeps.
public struct TranscriptReader: Sendable {
    static let maxTurns = 8
    static let maxCharacters = 2000
    private static let maxCandidates = 3
    static let maxChatMessages = 20
    static let maxChatCharacters = 4000
    static let maxChatBytes = 4 * 1024 * 1024

    private let root: URL
    private let blockSize: Int

    public init(root: URL = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".claude/projects"), blockSize: Int = 64 * 1024) {
        self.root = root
        self.blockSize = blockSize
    }

    /// The name of the folder that holds the conversations of a project path.
    public static func folderName(for path: String) -> String { Format.folderName(for: path) }

    /// The last turns of the last conversation of a project; empty when there is none.
    public func read(projectPath: String) -> Transcript {
        let folder = folder(for: projectPath)
        var bytesRead = 0
        var candidates: [(file: URL, timestamp: String)] = []
        for file in newestFirst(in: folder) where candidates.count < Self.maxCandidates {
            let scan = scan(file, maxTurns: 0)
            bytesRead += scan.bytesRead
            // A file without a real message is no candidate: a `/clear` in every pane leaves that many of them.
            if scan.isCLI, let timestamp = scan.timestamp { candidates.append((file, timestamp)) }
        }
        // All timestamps are ISO 8601 in UTC, so they sort as text.
        guard let file = candidates.max(by: { $0.timestamp < $1.timestamp })?.file else {
            return Transcript(turns: [], awaySummary: nil, fileName: nil, lastMessageUUID: nil, lastMessageTimestamp: nil,
                              bytesRead: bytesRead)
        }
        return transcript(of: file, bytesRead: bytesRead)
    }

    /// The last turns of each session's conversation `<id>.jsonl`, in the given order; an id that is no UUID,
    /// a missing file and a file without a real message are skipped, a repeated id is read once.
    public func read(projectPath: String, sessions: [String]) -> [Transcript] {
        var seen = Set<String>()
        return sessions.filter { seen.insert($0).inserted }
            .compactMap { file(projectPath: projectPath, session: $0) }
            .map { transcript(of: $0, bytesRead: 0) }
            .filter { !$0.isEmpty }
    }

    /// The last messages of a session's conversation `<id>.jsonl`, the oldest first, with every text of Claude;
    /// empty for an id that is no UUID, a missing file and a file without a real message.
    public func chat(projectPath: String, session: String) -> [ChatMessage] {
        file(projectPath: projectPath, session: session).map(chat(of:)) ?? []
    }

    /// The conversation file of a session; nil for an id that is no UUID. Claude Code moves the file to the folder
    /// of a worktree when the session enters one, so a file that is not in the project folder is looked up there.
    func file(projectPath: String, session: String) -> URL? {
        guard UUID(uuidString: session) != nil else { return nil }
        let folder = folder(for: projectPath), name = "\(session).\(Format.fileExtension)"
        let own = folder.appendingPathComponent(name)
        if FileManager.default.fileExists(atPath: own.path) { return own }
        // A worktree lives inside the project, so its folder name starts with that of the project and a hyphen.
        let prefix = folder.lastPathComponent + "-"
        let folders = (try? FileManager.default.contentsOfDirectory(atPath: root.path)) ?? []
        return folders.sorted().lazy.filter { $0.hasPrefix(prefix) }
            .map { self.root.appendingPathComponent($0).appendingPathComponent(name) }
            .first { FileManager.default.fileExists(atPath: $0.path) } ?? own
    }

    /// The last messages of one file, reading at most `maxChatBytes` backwards.
    func chat(of file: URL) -> [ChatMessage] {
        guard let lines = ReverseLines(url: file, blockSize: blockSize, limit: Self.maxChatBytes) else { return [] }
        var messages: [ChatMessage] = []
        while messages.count < Self.maxChatMessages, let data = lines.next() {
            guard let line = TranscriptLine(data, maxCharacters: Self.maxChatCharacters), line.kind != .awaySummary else { continue }
            messages.append(ChatMessage(sender: line.kind == .user ? .user : .claude, text: line.text, time: line.timestamp))
        }
        return messages.reversed()
    }

    /// The conversation folder of a project; Claude Code names it after the real path, so symlinks are resolved when it exists.
    private func folder(for projectPath: String) -> URL {
        let realPath = realpath(projectPath, nil).map { pointer in
            defer { free(pointer) }
            return String(cString: pointer)
        } ?? projectPath
        return root.appendingPathComponent(Self.folderName(for: realPath))
    }

    /// The last turns of one file, counting the bytes read before it.
    private func transcript(of file: URL, bytesRead: Int) -> Transcript {
        let scan = scan(file, maxTurns: Self.maxTurns)
        return Transcript(turns: scan.turns.reversed(), awaySummary: scan.awaySummary, fileName: file.lastPathComponent,
                          lastMessageUUID: scan.uuid, lastMessageTimestamp: scan.timestamp, bytesRead: bytesRead + scan.bytesRead)
    }

    /// The conversation files directly in a folder, the last modified first.
    private func newestFirst(in folder: URL) -> [URL] {
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.contentModificationDateKey])) ?? []
        return files.filter { $0.pathExtension == Format.fileExtension }
            .map { ($0, (try? $0.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate ?? .distantPast) }
            .sorted { $0.1 > $1.1 }
            .map(\.0)
    }

    /// What reading a file backwards found, with the turns from the last to the first.
    private struct Scan {
        var isCLI = false
        var uuid: String?
        var timestamp: String?
        var turns: [Transcript.Turn] = []
        var awaySummary: String?
        var bytesRead = 0
    }

    /// Reads a file backwards until it holds `maxTurns` turns, or one real message when that is zero.
    private func scan(_ file: URL, maxTurns: Int) -> Scan {
        var scan = Scan()
        guard let lines = ReverseLines(url: file, blockSize: blockSize) else { return scan }
        var entrypointKnown = false
        var answer: String?
        while let data = lines.next() {
            // The newest line that names an entrypoint decides for the file; another one than cli ends the scan.
            if !entrypointKnown, data.range(of: Format.entrypointKey) != nil {
                entrypointKnown = true
                scan.isCLI = data.range(of: Format.cliEntrypoint) != nil
                if !scan.isCLI { break }
            }
            guard let line = TranscriptLine(data) else { continue }
            if line.kind == .awaySummary {
                if scan.uuid == nil, scan.awaySummary == nil { scan.awaySummary = line.text }
                continue
            }
            if scan.uuid == nil { (scan.uuid, scan.timestamp) = (line.uuid, line.timestamp) }
            if line.kind == .user {
                scan.turns.append(Transcript.Turn(user: line.text, answer: answer))
                answer = nil
            } else if answer == nil {
                // Going backwards, the first text of Claude in a turn is its closing answer.
                answer = line.text
            }
            if scan.turns.count >= maxTurns { break }
        }
        scan.bytesRead = lines.bytesRead
        return scan
    }
}

/// Remembers the chat of each conversation file with its size and modification time, so an unchanged file is not read again.
public actor ChatCache {
    private struct Entry {
        let size: Int
        let modified: Date
        let messages: [ChatMessage]
    }

    private let reader: TranscriptReader
    private var entries: [URL: Entry] = [:]

    public init(reader: TranscriptReader = TranscriptReader()) {
        self.reader = reader
    }

    /// The chat of a session as `TranscriptReader.chat` gives it, read again only when its file changed.
    public func chat(projectPath: String, session: String) -> [ChatMessage] {
        guard let file = reader.file(projectPath: projectPath, session: session) else { return [] }
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: file.path),
              let size = attributes[.size] as? Int, let modified = attributes[.modificationDate] as? Date else {
            entries[file] = nil
            return []
        }
        if let entry = entries[file], entry.size == size, entry.modified == modified { return entry.messages }
        let messages = reader.chat(of: file)
        entries[file] = Entry(size: size, modified: modified, messages: messages)
        return messages
    }
}
