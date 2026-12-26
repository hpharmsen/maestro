import Foundation
import Testing
@testable import MaestroCore

private let projectPath = "/Users/x/proj/voorbeeld"

/// A string as a JSON string literal.
private func quoted(_ text: String) -> String {
    String(decoding: try! JSONEncoder().encode(text), as: UTF8.self)
}

/// Builds the lines of one made-up conversation file, in the key order and spacing of real files.
private struct Conversation {
    var lines: [String] = []
    private let hour: Int
    private let entrypoint: String
    private var minute = 0

    init(hour: Int = 0, entrypoint: String = "cli") {
        self.hour = hour
        self.entrypoint = entrypoint
    }

    /// The uuid of the next line and the fields that close it.
    private mutating func stamp() -> (uuid: String, tail: String) {
        minute += 1
        let uuid = "id-\(hour)-\(minute)"
        let time = String(format: "2026-01-01T%02d:%02d:00.000Z", hour, minute)
        let tail = "\"uuid\":\"\(uuid)\",\"timestamp\":\"\(time)\",\"userType\":\"external\",\"entrypoint\":\"\(entrypoint)\",\"cwd\":\"\(projectPath)\",\"sessionId\":\"s\"}"
        return (uuid, tail)
    }

    /// A user line with raw JSON as content; `extra` holds raw fields such as '"isMeta":true,'.
    @discardableResult mutating func user(content: String, extra: String = "") -> String {
        let (uuid, tail) = stamp()
        lines.append("{\"parentUuid\":null,\"isSidechain\":false,\"type\":\"user\",\"message\":{\"role\":\"user\",\"content\":\(content)},\(extra)\(tail)")
        return uuid
    }

    @discardableResult mutating func user(_ text: String, extra: String = "") -> String {
        user(content: quoted(text), extra: extra)
    }

    /// An assistant line with raw JSON blocks as content.
    @discardableResult mutating func claude(blocks: [String], model: String = "claude-voorbeeld-1", extra: String = "") -> String {
        let (uuid, tail) = stamp()
        lines.append("{\"parentUuid\":null,\"isSidechain\":false,\"message\":{\"model\":\"\(model)\",\"id\":\"m\",\"type\":\"message\",\"role\":\"assistant\",\"content\":[\(blocks.joined(separator: ","))]},\"type\":\"assistant\",\(extra)\(tail)")
        return uuid
    }

    @discardableResult mutating func claude(_ text: String) -> String {
        claude(blocks: [textBlock(text)])
    }

    /// A system line; an away_summary carries its text in `content`.
    @discardableResult mutating func system(subtype: String, content: String = "") -> String {
        let (uuid, tail) = stamp()
        lines.append("{\"parentUuid\":null,\"isSidechain\":false,\"type\":\"system\",\"subtype\":\"\(subtype)\",\"content\":\(quoted(content)),\(tail)")
        return uuid
    }

    /// The two lines that `/clear` leaves in a new file.
    mutating func clearEnvelope() {
        user("<local-command-caveat>Voorbeeld van een omhulsel</local-command-caveat>", extra: "\"isMeta\":true,")
        user("<command-name>/clear</command-name>\n<command-message>clear</command-message>\n<command-args></command-args>")
    }

    var text: String { lines.map { $0 + "\n" }.joined() }
}

private func textBlock(_ text: String) -> String { "{\"type\":\"text\",\"text\":\(quoted(text))}" }
private let thinkingBlock = "{\"type\":\"thinking\",\"thinking\":\"even denken\",\"signature\":\"x\"}"
private let toolUseBlock = "{\"type\":\"tool_use\",\"id\":\"t1\",\"name\":\"Read\",\"input\":{\"file_path\":\"/Users/x/proj/voorbeeld/knop.css\"}}"
private let toolResultContent = "[{\"tool_use_id\":\"t1\",\"type\":\"tool_result\",\"content\":\"inhoud van het bestand\"}]"

/// A reader on a fresh root with the folder of the example project in it.
private func makeProject(blockSize: Int = 64 * 1024) throws -> (TranscriptReader, URL) {
    let root = try makeTempDir()
    let folder = root.appendingPathComponent(TranscriptReader.folderName(for: projectPath))
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    return (TranscriptReader(root: root, blockSize: blockSize), folder)
}

/// Writes a conversation file; `age` is how many hours ago it was last modified.
private func write(_ text: String, to folder: URL, name: String = "a.jsonl", age: Double = 0) throws {
    let url = folder.appendingPathComponent(name)
    try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try Data(text.utf8).write(to: url)
    try FileManager.default.setAttributes([.modificationDate: Date(timeIntervalSinceNow: -age * 3600)], ofItemAtPath: url.path)
}

/// Reads the example project after writing one conversation file.
private func read(_ conversation: Conversation, blockSize: Int = 64 * 1024) throws -> Transcript {
    let (reader, folder) = try makeProject(blockSize: blockSize)
    try write(conversation.text, to: folder)
    return reader.read(projectPath: projectPath)
}

private func turn(_ user: String, _ answer: String?) -> Transcript.Turn { Transcript.Turn(user: user, answer: answer) }

// MARK: - Folder name

@Test(arguments: [
    ("/Users/x/proj/voorbeeld", "-Users-x-proj-voorbeeld"),
    ("/Users/x/Sites/voorbeeld.nl", "-Users-x-Sites-voorbeeld-nl"),
    ("/Users/x/proj/a_b c", "-Users-x-proj-a-b-c"),
    ("/Users/x/.claude", "-Users-x--claude"),
    ("/Users/x/Proj/VoorBeeld9", "-Users-x-Proj-VoorBeeld9"),
    ("/Users/x/proj/café", "-Users-x-proj-caf-"),
])
func folderNameReplacesEverythingButLettersAndDigits(path: String, name: String) {
    #expect(TranscriptReader.folderName(for: path) == name)
}

// MARK: - Choosing the conversation

@Test func missingRootGivesEmptyResult() throws {
    let reader = TranscriptReader(root: try makeTempDir().appendingPathComponent("bestaat-niet"))
    #expect(reader.read(projectPath: projectPath).isEmpty)
}

@Test func missingProjectFolderGivesEmptyResult() throws {
    let transcript = TranscriptReader(root: try makeTempDir()).read(projectPath: projectPath)
    #expect(transcript.isEmpty)
    #expect(transcript.turns.isEmpty)
    #expect(transcript.fileName == nil)
    #expect(transcript.lastMessageUUID == nil)
    #expect(transcript.awaySummary == nil)
}

@Test func folderWithoutFilesGivesEmptyResult() throws {
    let (reader, _) = try makeProject()
    #expect(reader.read(projectPath: projectPath).isEmpty)
}

@Test func emptyFileGivesEmptyResult() throws {
    let (reader, folder) = try makeProject()
    try write("", to: folder)
    #expect(reader.read(projectPath: projectPath).isEmpty)
}

@Test func conversationWithTheLatestRealMessageIsRead() throws {
    let (reader, folder) = try makeProject()
    var old = Conversation(hour: 1), new = Conversation(hour: 2)
    old.user("oude vraag")
    new.user("maak de knop blauw")
    try write(old.text, to: folder, name: "old.jsonl", age: 2)
    try write(new.text, to: folder, name: "new.jsonl", age: 1)
    let transcript = reader.read(projectPath: projectPath)
    #expect(transcript.fileName == "new.jsonl")
    #expect(transcript.turns == [turn("maak de knop blauw", nil)])
}

@Test func newestFileWithOnlySystemAndCostLinesIsPassedOver() throws {
    let (reader, folder) = try makeProject()
    var old = Conversation(hour: 1), new = Conversation(hour: 2)
    old.user("maak de knop blauw")
    new.system(subtype: "turn_duration")
    new.lines.append("{\"type\":\"cost-state\",\"totalCostUSD\":0.12,\"sessionId\":\"s\"}")
    try write(old.text, to: folder, name: "old.jsonl", age: 2)
    try write(new.text, to: folder, name: "new.jsonl")
    #expect(reader.read(projectPath: projectPath).fileName == "old.jsonl")
}

@Test func newestFileWithOnlyTheClearEnvelopeIsPassedOver() throws {
    let (reader, folder) = try makeProject()
    var old = Conversation(hour: 1), new = Conversation(hour: 2)
    old.user("maak de knop blauw")
    new.clearEnvelope()
    try write(old.text, to: folder, name: "old.jsonl", age: 2)
    try write(new.text, to: folder, name: "new.jsonl")
    #expect(reader.read(projectPath: projectPath).fileName == "old.jsonl")
}

@Test func onlyFilesWithoutRealMessageGiveEmptyResult() throws {
    var conversation = Conversation()
    conversation.clearEnvelope()
    #expect(try read(conversation).isEmpty)
}

@Test func lastMessageTimeBeatsModificationTime() throws {
    let (reader, folder) = try makeProject()
    var resumed = Conversation(hour: 1), other = Conversation(hour: 5)
    resumed.user("oude vraag")
    other.user("maak de knop blauw")
    try write(resumed.text, to: folder, name: "resumed.jsonl")
    try write(other.text, to: folder, name: "other.jsonl", age: 24)
    #expect(reader.read(projectPath: projectPath).fileName == "other.jsonl")
}

@Test func conversationFromAnotherEntrypointIsSkipped() throws {
    let (reader, folder) = try makeProject()
    var cli = Conversation(hour: 1), sdk = Conversation(hour: 2, entrypoint: "sdk-cli")
    cli.user("maak de knop blauw")
    sdk.user("vraag van een script")
    try write(cli.text, to: folder, name: "cli.jsonl", age: 2)
    try write(sdk.text, to: folder, name: "sdk.jsonl")
    #expect(reader.read(projectPath: projectPath).fileName == "cli.jsonl")
}

@Test func otherEntrypointsDoNotCountAsOneOfTheThreeNewest() throws {
    let (reader, folder) = try makeProject()
    var cli = Conversation(hour: 1)
    cli.user("maak de knop blauw")
    try write(cli.text, to: folder, name: "cli.jsonl", age: 9)
    for index in 1...4 {
        var sdk = Conversation(hour: 2, entrypoint: "sdk-cli")
        sdk.user("vraag van een script")
        try write(sdk.text, to: folder, name: "sdk\(index).jsonl", age: Double(index))
    }
    #expect(reader.read(projectPath: projectPath).fileName == "cli.jsonl")
}

/// 'Afsluiten' leaves a cleared conversation per Claude pane, all newer than the conversation HP worked in.
@Test func clearedConversationsDoNotCountAsOneOfTheThreeNewest() throws {
    let (reader, folder) = try makeProject()
    var old = Conversation(hour: 1)
    old.user("maak de knop blauw")
    try write(old.text, to: folder, name: "old.jsonl", age: 9)
    for index in 1...3 {
        var cleared = Conversation(hour: 2)
        cleared.clearEnvelope()
        try write(cleared.text, to: folder, name: "cleared\(index).jsonl", age: Double(index))
    }
    #expect(reader.read(projectPath: projectPath).fileName == "old.jsonl")
}

@Test func onlyTheThreeNewestFilesAreCandidates() throws {
    let (reader, folder) = try makeProject()
    for index in 1...4 {
        // The oldest file by modification time holds the newest message.
        var conversation = Conversation(hour: index)
        conversation.user("vraag \(index)")
        try write(conversation.text, to: folder, name: "c\(index).jsonl", age: Double(index))
    }
    #expect(reader.read(projectPath: projectPath).fileName == "c3.jsonl")
}

@Test func fileInSubfolderIsNotChosen() throws {
    let (reader, folder) = try makeProject()
    var conversation = Conversation()
    conversation.user("vraag van een subagent")
    try write(conversation.text, to: folder, name: "subagents/agent.jsonl")
    #expect(reader.read(projectPath: projectPath).isEmpty)
}

// MARK: - What counts as a message

@Test func userContentAsTextAndAsTextBlocksBothCount() throws {
    var conversation = Conversation()
    conversation.user("maak de knop blauw")
    conversation.user(content: "[\(textBlock("en de rand"))," + "\(textBlock("ook"))]")
    #expect(try read(conversation).turns == [turn("maak de knop blauw", nil), turn("en de rand\nook", nil)])
}

@Test func assistantLineYieldsOnlyItsText() throws {
    var conversation = Conversation()
    conversation.user("maak de knop blauw")
    conversation.claude(blocks: [thinkingBlock, textBlock("De knop is blauw."), toolUseBlock])
    #expect(try read(conversation).turns == [turn("maak de knop blauw", "De knop is blauw.")])
}

@Test func assistantLineWithoutTextDoesNotCount() throws {
    var conversation = Conversation()
    conversation.user("maak de knop blauw")
    let answer = conversation.claude("De knop is blauw.")
    conversation.claude(blocks: [thinkingBlock, toolUseBlock])
    conversation.claude(blocks: [textBlock("")])
    let transcript = try read(conversation)
    #expect(transcript.turns == [turn("maak de knop blauw", "De knop is blauw.")])
    #expect(transcript.lastMessageUUID == answer)
}

/// Each case is the raw content and the raw extra fields of a user line that is not HP speaking.
@Test(arguments: [
    (toolResultContent, ""),
    (quoted("Voorbeeld van een verborgen bericht"), "\"isMeta\":true,"),
    (quoted("Voorbeeld van een samenvatting"), "\"isCompactSummary\":true,"),
    (quoted("Voorbeeld van een melding"), "\"origin\":{\"kind\":\"task-notification\"},"),
    (quoted("<task-notification>klaar</task-notification>"), ""),
    (quoted("<command-name>/clear</command-name>"), ""),
    (quoted("<local-command-stdout>uitvoer</local-command-stdout>"), ""),
    (quoted("<local-command-caveat>omhulsel</local-command-caveat>"), ""),
    (quoted("<bash-input>ls</bash-input>"), ""),
    (quoted("<bash-stdout>knop.css</bash-stdout>"), ""),
    (quoted("[Request interrupted by user]"), ""),
    ("[\(textBlock("[Request interrupted by user for tool use]"))]", ""),
    (quoted("  \n"), ""),
])
func userLineThatIsNotFromHPDoesNotCount(content: String, extra: String) throws {
    var conversation = Conversation()
    conversation.user("maak de knop blauw")
    let answer = conversation.claude("De knop is blauw.")
    conversation.user(content: content, extra: extra)
    let transcript = try read(conversation)
    #expect(transcript.turns == [turn("maak de knop blauw", "De knop is blauw.")])
    #expect(transcript.lastMessageUUID == answer)
}

@Test func humanOriginCounts() throws {
    var conversation = Conversation()
    conversation.user("maak de knop blauw", extra: "\"origin\":{\"kind\":\"human\"},\"isMeta\":false,")
    #expect(try read(conversation).turns == [turn("maak de knop blauw", nil)])
}

@Test func slashCommandWithArgumentsCounts() throws {
    let command = "<command-message>hp:plan</command-message>\n<command-name>/hp:plan</command-name>\n<command-args>maak de knop blauw</command-args>"
    var conversation = Conversation()
    conversation.user(command)
    #expect(try read(conversation).turns == [turn("/hp:plan maak de knop blauw", nil)])
}

@Test func syntheticAndApiErrorAnswersDoNotCount() throws {
    var conversation = Conversation()
    conversation.user("maak de knop blauw")
    let answer = conversation.claude("De knop is blauw.")
    conversation.claude(blocks: [textBlock("Voorbeeld zonder antwoord")], model: "<synthetic>")
    conversation.claude(blocks: [textBlock("Voorbeeld van een storing")], extra: "\"isApiErrorMessage\":true,")
    let transcript = try read(conversation)
    #expect(transcript.turns == [turn("maak de knop blauw", "De knop is blauw.")])
    #expect(transcript.lastMessageUUID == answer)
}

// MARK: - The window

@Test func onlyTheClosingAnswerOfATurnComesAlong() throws {
    var conversation = Conversation()
    conversation.user("maak de knop blauw")
    conversation.claude(blocks: [textBlock("Ik kijk eerst."), toolUseBlock])
    conversation.user(content: toolResultContent)
    conversation.claude(blocks: [textBlock("Nu de kleur."), toolUseBlock])
    conversation.user(content: toolResultContent)
    conversation.claude("De knop is blauw.")
    conversation.user("dank")
    #expect(try read(conversation).turns == [turn("maak de knop blauw", "De knop is blauw."), turn("dank", nil)])
}

@Test func twelveTurnsGiveTheLastEightInOrder() throws {
    var conversation = Conversation()
    for index in 1...12 {
        conversation.user("vraag \(index)")
        conversation.claude("antwoord \(index)")
    }
    #expect(try read(conversation).turns == (5...12).map { turn("vraag \($0)", "antwoord \($0)") })
}

@Test func longMessagesAreCutAtTwoThousandCharacters() throws {
    var conversation = Conversation()
    conversation.user(String(repeating: "é", count: 5000))
    conversation.claude(String(repeating: "b", count: 5000))
    let turns = try read(conversation).turns
    #expect(turns.first?.user == String(repeating: "é", count: 2000))
    #expect(turns.first?.answer == String(repeating: "b", count: 2000))
}

@Test func awaySummaryAfterTheLastMessageComesAlong() throws {
    var conversation = Conversation()
    conversation.user("maak de knop blauw")
    conversation.system(subtype: "away_summary", content: "Oude tussenstand.")
    conversation.claude("De knop is blauw.")
    conversation.system(subtype: "away_summary", content: "De knop is blauw, de rand nog niet.")
    #expect(try read(conversation).awaySummary == "De knop is blauw, de rand nog niet.")
}

@Test func awaySummaryBeforeTheLastMessageStaysOut() throws {
    var conversation = Conversation()
    conversation.user("maak de knop blauw")
    conversation.system(subtype: "away_summary", content: "Oude tussenstand.")
    conversation.claude("De knop is blauw.")
    let transcript = try read(conversation)
    #expect(transcript.awaySummary == nil)
    #expect(transcript.turns == [turn("maak de knop blauw", "De knop is blauw.")])
}

@Test func uuidIsThatOfTheLastRealMessage() throws {
    var conversation = Conversation()
    conversation.user("maak de knop blauw")
    let answer = conversation.claude("De knop is blauw.")
    conversation.system(subtype: "turn_duration")
    conversation.system(subtype: "away_summary", content: "Tussenstand.")
    conversation.lines.append("{\"type\":\"last-prompt\",\"lastPrompt\":\"maak de knop blauw\",\"sessionId\":\"s\"}")
    #expect(try read(conversation).lastMessageUUID == answer)
}

@Test func assistantTextWithoutAnyUserMessageGivesUUIDButNoTurns() throws {
    var conversation = Conversation()
    let answer = conversation.claude("De knop is blauw.")
    let transcript = try read(conversation)
    #expect(transcript.turns.isEmpty)
    #expect(transcript.lastMessageUUID == answer)
    #expect(!transcript.isEmpty)
}

// MARK: - Lines the reader does not understand

@Test func otherTypesAndBrokenLinesAreSkipped() throws {
    var conversation = Conversation()
    conversation.lines.append("{\"type\":\"mode\",\"mode\":\"normal\",\"sessionId\":\"s\"}")
    conversation.user("maak de knop blauw")
    conversation.lines += [
        "dit is geen JSON",
        "{\"type\":\"user\",\"message\":{\"role\":\"user\",\"content\":\"afgebroken",
        "[\"type\":\"user\"]",
        "{\"type\":\"user\",\"message\":\"geen object\",\"uuid\":7,\"timestamp\":null}",
        "{\"type\":\"user\",\"message\":{\"role\":\"user\",\"content\":\"zonder uuid\"},\"entrypoint\":\"cli\"}",
        "{\"type\":\"file-history-snapshot\",\"snapshot\":{\"note\":{\"type\":\"user\"}}}",
        "",
    ]
    conversation.claude("De knop is blauw.")
    conversation.lines.append("\u{FFFD}\u{0}\u{1}")
    #expect(try read(conversation).turns == [turn("maak de knop blauw", "De knop is blauw.")])
}

@Test func fileWithoutTrailingNewlineIsRead() throws {
    let (reader, folder) = try makeProject()
    var conversation = Conversation()
    conversation.user("maak de knop blauw")
    let answer = conversation.claude("De knop is blauw.")
    try write(conversation.lines.joined(separator: "\n"), to: folder)
    let transcript = reader.read(projectPath: projectPath)
    #expect(transcript.turns == [turn("maak de knop blauw", "De knop is blauw.")])
    #expect(transcript.lastMessageUUID == answer)
}

/// Tiny blocks split every line, and every multi-byte character, across block boundaries.
@Test(arguments: [1, 2, 3, 7, 16, 100, 1000])
func blockBoundariesDoNotChangeTheResult(blockSize: Int) throws {
    var conversation = Conversation()
    for index in 1...3 {
        conversation.user("vraag \(index): één café ☕ voor de 👩‍💻")
        conversation.claude("antwoord \(index): crème brûlée 🍮")
    }
    conversation.system(subtype: "away_summary", content: "Tussenstand: klaar ✅")
    let whole = try read(conversation), blocks = try read(conversation, blockSize: blockSize)
    #expect(blocks.turns == whole.turns)
    #expect(blocks.turns.count == 3)
    #expect(blocks.turns.last == turn("vraag 3: één café ☕ voor de 👩‍💻", "antwoord 3: crème brûlée 🍮"))
    #expect(blocks.awaySummary == "Tussenstand: klaar ✅")
    #expect(blocks.lastMessageUUID == whole.lastMessageUUID)
}

// MARK: - Memory

/// A tool result line of the given size that would count as a message of HP if it were decoded.
private func hugeToolResultLine(bytes: Int) -> String {
    var conversation = Conversation(hour: 23)
    conversation.user(String(repeating: "x", count: bytes), extra: "\"sourceToolAssistantUUID\":\"t1\",")
    return conversation.lines[0]
}

@Test func twentyMegabyteFileIsReadFromTheEnd() throws {
    let (reader, folder) = try makeProject()
    defer { try? FileManager.default.removeItem(at: folder) }
    try write("", to: folder)
    let filler = hugeToolResultLine(bytes: 1024 * 1024) + "\n"
    for _ in 1...20 { try append(filler, to: folder.appendingPathComponent("a.jsonl")) }
    // Eight turns of 12 KB each: the window sits in the last 100 KB.
    var conversation = Conversation()
    for index in 1...8 {
        conversation.user("vraag \(index) " + String(repeating: "v", count: 6000))
        conversation.claude("antwoord \(index) " + String(repeating: "a", count: 6000))
    }
    try append(conversation.text, to: folder.appendingPathComponent("a.jsonl"))

    let transcript = reader.read(projectPath: projectPath)
    #expect(transcript.turns.count == 8)
    #expect(transcript.turns.first?.user.hasPrefix("vraag 1 ") == true)
    #expect(transcript.turns.last?.answer?.hasPrefix("antwoord 8 ") == true)
    #expect(transcript.bytesRead > 0)
    #expect(transcript.bytesRead < 2_000_000)
}

@Test func hugeToolResultBetweenTwoTurnsIsSkippedWithoutDecoding() throws {
    var conversation = Conversation()
    conversation.user("maak de knop blauw")
    conversation.claude("De knop is blauw.")
    conversation.lines.append(hugeToolResultLine(bytes: 1024 * 1024))
    conversation.user("en nu de rand")
    conversation.claude("De rand is rood.")
    #expect(try read(conversation).turns == [turn("maak de knop blauw", "De knop is blauw."), turn("en nu de rand", "De rand is rood.")])
}

// MARK: - Remembered sessions

private let sessionA = "0b6c7c1e-1111-4a8e-9a55-000000000001", sessionB = "0b6c7c1e-2222-4a8e-9a55-000000000002"

@Test func twoSessionsWithAFileGiveTwoTranscriptsWithTheirOwnTurns() throws {
    let (reader, folder) = try makeProject()
    var a = Conversation(hour: 1), b = Conversation(hour: 2), other = Conversation(hour: 3)
    a.user("vraag van A")
    a.claude("antwoord van A")
    b.user("vraag van B")
    other.user("vraag van een ander gesprek")
    try write(a.text, to: folder, name: "\(sessionA).jsonl")
    try write(b.text, to: folder, name: "\(sessionB).jsonl")
    try write(other.text, to: folder, name: "ander.jsonl")
    let transcripts = reader.read(projectPath: projectPath, sessions: [sessionA, sessionB])
    #expect(transcripts.map(\.fileName) == ["\(sessionA).jsonl", "\(sessionB).jsonl"])
    #expect(transcripts.map(\.turns) == [[turn("vraag van A", "antwoord van A")], [turn("vraag van B", nil)]])
}

@Test func sessionWithoutFileIsSkipped() throws {
    let (reader, folder) = try makeProject()
    var b = Conversation(hour: 2)
    b.user("vraag van B")
    try write(b.text, to: folder, name: "\(sessionB).jsonl")
    let transcripts = reader.read(projectPath: projectPath, sessions: [sessionA, sessionB])
    #expect(transcripts.map(\.fileName) == ["\(sessionB).jsonl"])
}

@Test(arguments: ["../\(sessionA)", "geen-uuid", "", "\(sessionA)/../\(sessionA)"])
func sessionThatIsNoUUIDIsSkipped(session: String) throws {
    let (reader, folder) = try makeProject()
    var conversation = Conversation()
    conversation.user("vraag")
    try write(conversation.text, to: folder, name: "geen-uuid.jsonl")
    try write(conversation.text, to: folder, name: "\(sessionA).jsonl")
    #expect(reader.read(projectPath: projectPath, sessions: [session]).isEmpty)
}

@Test func sessionFileWithoutRealMessageIsSkipped() throws {
    let (reader, folder) = try makeProject()
    var conversation = Conversation()
    conversation.clearEnvelope()
    try write(conversation.text, to: folder, name: "\(sessionA).jsonl")
    #expect(reader.read(projectPath: projectPath, sessions: [sessionA]).isEmpty)
}

@Test func sessionNamedTwiceIsReadOnce() throws {
    let (reader, folder) = try makeProject()
    var conversation = Conversation()
    conversation.user("vraag")
    try write(conversation.text, to: folder, name: "\(sessionA).jsonl")
    #expect(reader.read(projectPath: projectPath, sessions: [sessionA, sessionA]).count == 1)
}

@Test func noSessionsGiveNoTranscripts() throws {
    let (reader, _) = try makeProject()
    #expect(reader.read(projectPath: projectPath, sessions: []).isEmpty)
}

// MARK: - Chat of a session

/// Writes a conversation as the file of session A and reads its chat.
private func chat(_ conversation: Conversation) throws -> [ChatMessage] {
    let (reader, folder) = try makeProject()
    try write(conversation.text, to: folder, name: "\(sessionA).jsonl")
    return reader.chat(projectPath: projectPath, session: sessionA)
}

private func hp(_ text: String) -> (ChatMessage.Sender, String) { (.user, text) }
private func claude(_ text: String) -> (ChatMessage.Sender, String) { (.claude, text) }

/// The senders and texts of a chat, to compare without the times.
private func lines(_ messages: [ChatMessage]) -> [String] { messages.map { "\($0.sender): \($0.text)" } }
private func lines(_ pairs: (ChatMessage.Sender, String)...) -> [String] { pairs.map { "\($0.0): \($0.1)" } }

@Test func chatHoldsTheInterimTextsOfClaudeInOrder() throws {
    var conversation = Conversation()
    conversation.user("maak de knop blauw")
    conversation.claude(blocks: [textBlock("Ik kijk eerst."), toolUseBlock])
    conversation.user(content: toolResultContent)
    conversation.claude(blocks: [thinkingBlock, textBlock("Nu de kleur."), toolUseBlock])
    conversation.user(content: toolResultContent)
    conversation.claude("De knop is blauw.")
    let messages = try chat(conversation)
    #expect(lines(messages) == lines(hp("maak de knop blauw"), claude("Ik kijk eerst."), claude("Nu de kleur."), claude("De knop is blauw.")))
    #expect(messages.first?.time == "2026-01-01T00:01:00.000Z")
}

@Test func chatHoldsEveryTextBlockOfAnAssistantLine() throws {
    var conversation = Conversation()
    conversation.user("maak de knop blauw")
    conversation.claude(blocks: [textBlock("Eerst dit."), toolUseBlock, textBlock("Dan dat.")])
    #expect(lines(try chat(conversation)) == lines(hp("maak de knop blauw"), claude("Eerst dit.\nDan dat.")))
}

@Test func thirtyMessagesGiveTheLastTwenty() throws {
    var conversation = Conversation()
    for index in 1...15 {
        conversation.user("vraag \(index)")
        conversation.claude("antwoord \(index)")
    }
    let expected = (6...15).flatMap { ["user: vraag \($0)", "claude: antwoord \($0)"] }
    #expect(lines(try chat(conversation)) == expected)
}

@Test func longChatMessageIsCutAtFourThousandCharacters() throws {
    var conversation = Conversation()
    conversation.user(String(repeating: "é", count: 10_000))
    conversation.claude(String(repeating: "b", count: 10_000))
    #expect(try chat(conversation).map(\.text) == [String(repeating: "é", count: 4000), String(repeating: "b", count: 4000)])
}

@Test func linesThatAreNoRealMessageStayOutOfTheChat() throws {
    var conversation = Conversation()
    conversation.user("maak de knop blauw")
    conversation.user("Voorbeeld van een verborgen bericht", extra: "\"isMeta\":true,")
    conversation.user(content: toolResultContent)
    conversation.user("<command-name>/clear</command-name>")
    conversation.claude(blocks: [textBlock("Voorbeeld zonder antwoord")], model: "<synthetic>")
    conversation.system(subtype: "away_summary", content: "Tussenstand.")
    conversation.claude("De knop is blauw.")
    #expect(lines(try chat(conversation)) == lines(hp("maak de knop blauw"), claude("De knop is blauw.")))
}

@Test func slashCommandWithArgumentsShowsAsNameAndArguments() throws {
    var conversation = Conversation()
    conversation.user("<command-message>hp:build</command-message>\n<command-name>/hp:build</command-name>\n<command-args>[Image #1]\nZie image. Dit komt op de iPhone in beeld.</command-args>")
    conversation.claude("Ik kijk.")
    #expect(lines(try chat(conversation)) == lines(hp("/hp:build [Image #1]\nZie image. Dit komt op de iPhone in beeld."), claude("Ik kijk.")))
}

@Test func slashCommandWithoutArgumentsShowsAsName() throws {
    var conversation = Conversation()
    conversation.user("<command-message>publish</command-message>\n<command-name>/publish</command-name>")
    conversation.claude("Gepubliceerd.")
    #expect(lines(try chat(conversation)) == lines(hp("/publish"), claude("Gepubliceerd.")))
}

@Test func chatWithoutRealMessageIsEmpty() throws {
    var conversation = Conversation()
    conversation.clearEnvelope()
    #expect(try chat(conversation).isEmpty)
}

@Test func chatOfSessionWithoutFileIsEmpty() throws {
    let (reader, _) = try makeProject()
    #expect(reader.chat(projectPath: projectPath, session: sessionA).isEmpty)
}

@Test(arguments: ["../\(sessionA)", "geen-uuid", ""])
func chatOfSessionThatIsNoUUIDIsEmpty(session: String) throws {
    let (reader, folder) = try makeProject()
    var conversation = Conversation()
    conversation.user("vraag")
    try write(conversation.text, to: folder, name: "geen-uuid.jsonl")
    #expect(reader.chat(projectPath: projectPath, session: session).isEmpty)
}

@Test func brokenLineIsSkippedInTheChat() throws {
    var conversation = Conversation()
    conversation.user("maak de knop blauw")
    conversation.lines += ["dit is geen JSON", "{\"type\":\"user\",\"message\":{\"role\":\"user\",\"content\":\"afgebroken"]
    conversation.claude("De knop is blauw.")
    #expect(lines(try chat(conversation)) == lines(hp("maak de knop blauw"), claude("De knop is blauw.")))
}

@Test func chatReadsAtMostFourMegabytes() throws {
    let (reader, folder) = try makeProject()
    defer { try? FileManager.default.removeItem(at: folder) }
    let file = folder.appendingPathComponent("\(sessionA).jsonl")
    var early = Conversation(hour: 1)
    early.user("vraag van lang geleden")
    try write(early.text, to: folder, name: file.lastPathComponent)
    let filler = hugeToolResultLine(bytes: 1024 * 1024) + "\n"
    for _ in 1...6 { try append(filler, to: file) }
    var late = Conversation(hour: 2)
    late.user("maak de knop blauw")
    late.claude("De knop is blauw.")
    try append(late.text, to: file)
    #expect(lines(reader.chat(projectPath: projectPath, session: sessionA)) == lines(hp("maak de knop blauw"), claude("De knop is blauw.")))
}

@Test func chatCacheDoesNotReadAnUnchangedFileAgain() async throws {
    let (reader, folder) = try makeProject()
    var conversation = Conversation()
    conversation.user("maak de knop blauw")
    try write(conversation.text, to: folder, name: "\(sessionA).jsonl")
    let file = folder.appendingPathComponent("\(sessionA).jsonl").path
    let cache = ChatCache(reader: reader)
    let first = await cache.chat(projectPath: projectPath, session: sessionA)
    try FileManager.default.setAttributes([.posixPermissions: 0o000], ofItemAtPath: file)
    defer { try? FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: file) }
    #expect(reader.chat(projectPath: projectPath, session: sessionA).isEmpty)
    #expect(lines(await cache.chat(projectPath: projectPath, session: sessionA)) == lines(first))
    #expect(lines(first) == lines(hp("maak de knop blauw")))
}

@Test func chatCacheReadsAChangedFileAgain() async throws {
    let (reader, folder) = try makeProject()
    var conversation = Conversation()
    conversation.user("maak de knop blauw")
    try write(conversation.text, to: folder, name: "\(sessionA).jsonl")
    let cache = ChatCache(reader: reader)
    _ = await cache.chat(projectPath: projectPath, session: sessionA)
    conversation.claude("De knop is blauw.")
    try write(conversation.text, to: folder, name: "\(sessionA).jsonl")
    #expect(lines(await cache.chat(projectPath: projectPath, session: sessionA)) == lines(hp("maak de knop blauw"), claude("De knop is blauw.")))
}

@Test func chatCacheOfSessionWithoutFileIsEmpty() async throws {
    let (reader, _) = try makeProject()
    #expect(await ChatCache(reader: reader).chat(projectPath: projectPath, session: sessionA).isEmpty)
}

// MARK: - A session that moved to a worktree

/// The folder Claude Code moves a conversation to when its session enters a worktree of the example project.
private func worktreeFolder(of folder: URL) throws -> URL {
    let moved = folder.deletingLastPathComponent().appendingPathComponent(folder.lastPathComponent + "--worktrees-fix-knop")
    try FileManager.default.createDirectory(at: moved, withIntermediateDirectories: true)
    return moved
}

@Test func chatOfASessionThatMovedToAWorktreeIsFound() throws {
    let (reader, folder) = try makeProject()
    var conversation = Conversation()
    conversation.user("maak de knop blauw")
    conversation.claude("De knop is blauw.")
    try write(conversation.text, to: worktreeFolder(of: folder), name: "\(sessionA).jsonl")
    #expect(lines(reader.chat(projectPath: projectPath, session: sessionA)) == lines(hp("maak de knop blauw"), claude("De knop is blauw.")))
}

@Test func transcriptOfASessionThatMovedToAWorktreeIsFound() throws {
    let (reader, folder) = try makeProject()
    var conversation = Conversation()
    conversation.user("maak de knop blauw")
    try write(conversation.text, to: worktreeFolder(of: folder), name: "\(sessionA).jsonl")
    #expect(reader.read(projectPath: projectPath, sessions: [sessionA]).map(\.turns) == [[turn("maak de knop blauw", nil)]])
}

@Test func fileInTheProjectFolderWinsFromOneInAWorktree() throws {
    let (reader, folder) = try makeProject()
    var own = Conversation(), moved = Conversation()
    own.user("in de projectmap")
    moved.user("in de worktree")
    try write(own.text, to: folder, name: "\(sessionA).jsonl")
    try write(moved.text, to: worktreeFolder(of: folder), name: "\(sessionA).jsonl")
    #expect(reader.chat(projectPath: projectPath, session: sessionA).map(\.text) == ["in de projectmap"])
}

@Test func sessionInTheFolderOfAnotherProjectIsNotFound() throws {
    let (reader, folder) = try makeProject()
    var conversation = Conversation()
    conversation.user("vraag")
    // 'voorbeeld2' starts with the same letters but is another project.
    let other = folder.deletingLastPathComponent().appendingPathComponent(folder.lastPathComponent + "2")
    try write(conversation.text, to: other, name: "\(sessionA).jsonl")
    #expect(reader.chat(projectPath: projectPath, session: sessionA).isEmpty)
}

// MARK: - Pasted text

/// A pasted text as Claude Code writes it: a tag line, the text and a closing tag line that carries the id too.
private func pasted(_ text: String, id: String = "6511") -> String {
    "<pasted_content id=\"\(id)\">\n\(text)\n</pasted_content id=\"\(id)\">"
}

@Test func pastedTextShowsWithoutItsTagLines() throws {
    var conversation = Conversation()
    conversation.user(pasted("eerste regel\ntweede regel"))
    #expect(try read(conversation).turns == [turn("eerste regel\ntweede regel", nil)])
    #expect(lines(try chat(conversation)) == lines(hp("eerste regel\ntweede regel")))
}

@Test func textAroundPastedTextStays() throws {
    var conversation = Conversation()
    conversation.user("kijk hiernaar\n" + pasted("geplakte regel") + "\nwat vind je ervan?")
    #expect(try read(conversation).turns == [turn("kijk hiernaar\ngeplakte regel\nwat vind je ervan?", nil)])
}

@Test func messageOfOnlyPasteTagsDoesNotCount() throws {
    var conversation = Conversation()
    conversation.user("maak de knop blauw")
    let answer = conversation.claude("De knop is blauw.")
    conversation.user("<pasted_content id=\"6511\">\n</pasted_content id=\"6511\">")
    let transcript = try read(conversation)
    #expect(transcript.turns == [turn("maak de knop blauw", "De knop is blauw.")])
    #expect(transcript.lastMessageUUID == answer)
    #expect(lines(try chat(conversation)) == lines(hp("maak de knop blauw"), claude("De knop is blauw.")))
}

@Test func pasteTagInATextOfClaudeStays() throws {
    let answer = "Zo ziet de tag eruit:\n<pasted_content id=\"1\">\nen dan de tekst."
    var conversation = Conversation()
    conversation.user("hoe bewaar je geplakte tekst?")
    conversation.claude(answer)
    #expect(try read(conversation).turns == [turn("hoe bewaar je geplakte tekst?", answer)])
    #expect(lines(try chat(conversation)) == lines(hp("hoe bewaar je geplakte tekst?"), claude(answer)))
}

@Test func twoPastedTextsWithLettersInTheIdBothLoseTheirTagLines() throws {
    var conversation = Conversation()
    conversation.user(pasted("eerste blok", id: "991f") + "\nen ook\n" + pasted("tweede blok", id: "a0B3"))
    #expect(try read(conversation).turns == [turn("eerste blok\nen ook\ntweede blok", nil)])
}

@Test func pasteTagInTheMiddleOfALineStays() throws {
    let text = "de tag <pasted_content id=\"6511\"> staat in het bestand"
    var conversation = Conversation()
    conversation.user(text)
    #expect(try read(conversation).turns == [turn(text, nil)])
}
