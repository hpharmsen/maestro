import Foundation
import Testing
@testable import MaestroCore

private let expectedHooks: [(event: String, matcher: String?, state: String)] = [
    ("UserPromptSubmit", nil, "busy"),
    ("PostToolUse", nil, "busy"),
    ("Stop", nil, "waiting"),
    ("PreToolUse", "AskUserQuestion", "waiting"),
    ("PermissionRequest", nil, "waiting"),
    ("Notification", "idle_prompt|agent_needs_input|elicitation_dialog|permission_prompt", "waiting"),
]

/// The generated 'hooks' object: event name to its list of entries.
private func generatedHooks() throws -> [String: [[String: Any]]] {
    let root = try JSONSerialization.jsonObject(with: HookSettings.json()) as? [String: Any]
    return try #require(root?["hooks"] as? [String: [[String: Any]]])
}

/// The single command of one hook event.
private func command(for event: String) throws -> String {
    let entry = try #require(try generatedHooks()[event]?.first)
    let hook = try #require((entry["hooks"] as? [[String: String]])?.first)
    return try #require(hook["command"])
}

@Test func settingsHoldOnlyHooks() throws {
    let root = try #require(try JSONSerialization.jsonObject(with: HookSettings.json()) as? [String: Any])
    #expect(Array(root.keys) == ["hooks"])
}

@Test func settingsHoldExactlyTheSevenHookEvents() throws {
    #expect(Set(try generatedHooks().keys) == Set(expectedHooks.map(\.event) + ["SessionStart"]))
}

@Test func sessionStartHasNoMatcher() throws {
    let entry = try #require(try generatedHooks()["SessionStart"]?.first)
    #expect(Set(entry.keys) == ["hooks"])
}

@Test func everyEventHasOneEntryWithOneCommandHook() throws {
    for (event, entries) in try generatedHooks() {
        #expect(entries.count == 1, "\(event)")
        let hooks = try #require(entries.first?["hooks"] as? [[String: String]])
        #expect(hooks.count == 1, "\(event)")
        #expect(hooks.first?["type"] == "command", "\(event)")
    }
}

@Test func everyEventHasTheRightMatcherOrNoMatcherKey() throws {
    let hooks = try generatedHooks()
    for expected in expectedHooks {
        let entry = try #require(hooks[expected.event]?.first)
        #expect(entry["matcher"] as? String == expected.matcher, "\(expected.event)")
        #expect(Set(entry.keys) == (expected.matcher == nil ? ["hooks"] : ["hooks", "matcher"]), "\(expected.event)")
    }
}

@Test func everyCommandAppendsTheRightStateToTheEventsFile() throws {
    for expected in expectedHooks {
        let expectedCommand = #"echo "$MAESTRO_PANE \#(expected.state)" >> "$MAESTRO_EVENTS""#
        #expect(try command(for: expected.event).hasSuffix(expectedCommand), "\(expected.event)")
    }
}

/// Runs a hook command the way Claude Code does: through sh, with the pane environment and a JSON payload on stdin.
private func runHook(_ event: String, pane: PaneID, events: URL, payload: String = "{}", environment: [String: String] = [:]) throws {
    let process = Process(), stdin = Pipe()
    process.executableURL = URL(fileURLWithPath: "/bin/sh")
    process.arguments = ["-c", try command(for: event)]
    process.environment = ["MAESTRO_PANE": pane.rawValue, "MAESTRO_EVENTS": events.path].merging(environment) { $1 }
    process.standardInput = stdin
    try process.run()
    // A state hook never reads its payload; when it ends before the write, that must be an error here
    // and not a SIGPIPE that ends the whole test run.
    _ = fcntl(stdin.fileHandleForWriting.fileDescriptor, F_SETNOSIGPIPE, 1)
    try? stdin.fileHandleForWriting.write(contentsOf: Data(payload.utf8))
    try stdin.fileHandleForWriting.close()
    process.waitUntilExit()
    #expect(process.terminationStatus == 0)
}

/// Feeds the state lines read since the last call to the tracker; one result per state line.
@MainActor private func applyNew(_ log: HookEventLog, to tracker: AttentionTracker) -> [Bool] {
    log.readNew().compactMap { if case .state(let event) = $0 { tracker.apply(event) } else { nil } }
}

@Test func sessionStartReportsTheConversationOfThePane() throws {
    let log = HookEventLog(fileURL: try makeTempDir().appendingPathComponent("dir with space/events"))
    log.reset()
    let pane = PaneID(), id = UUID().uuidString.lowercased()
    try runHook("SessionStart", pane: pane, events: log.fileURL, payload: #"{"session_id": "\#(id)", "source": "startup"}"#)
    try runHook("SessionStart", pane: pane, events: log.fileURL, payload: #"{"source":"clear","session_id":"\#(id)"}"#)
    #expect(log.readNew() == [.session(pane: pane, id: id), .session(pane: pane, id: id)])
}

/// A spare that the background daemon of Claude Code keeps ready inherits the pane, but has no job and never writes a conversation.
@Test func sessionStartOfABackgroundSpareWritesNothing() throws {
    let log = HookEventLog(fileURL: try makeTempDir().appendingPathComponent("events"))
    log.reset()
    let payload = #"{"session_id": "\#(UUID().uuidString.lowercased())", "source": "startup"}"#
    try runHook("SessionStart", pane: PaneID(), events: log.fileURL, payload: payload,
                environment: ["CLAUDE_CODE_SESSION_KIND": "bg", "CLAUDE_BG_BACKEND": "daemon"])
    #expect(try Data(contentsOf: log.fileURL).isEmpty)
}

@Test func sessionStartOfABackgroundJobReportsItsConversation() throws {
    let log = HookEventLog(fileURL: try makeTempDir().appendingPathComponent("events"))
    log.reset()
    let pane = PaneID(), id = UUID().uuidString.lowercased()
    try runHook("SessionStart", pane: pane, events: log.fileURL, payload: #"{"session_id": "\#(id)", "source": "resume"}"#,
                environment: ["CLAUDE_CODE_SESSION_KIND": "bg", "CLAUDE_JOB_DIR": "/tmp/jobs/abc"])
    #expect(log.readNew() == [.session(pane: pane, id: id)])
}

@Test func sessionStartWithoutSessionIDWritesNothing() throws {
    let log = HookEventLog(fileURL: try makeTempDir().appendingPathComponent("events"))
    log.reset()
    try runHook("SessionStart", pane: PaneID(), events: log.fileURL, payload: #"{"source": "startup"}"#)
    try runHook("SessionStart", pane: PaneID(), events: log.fileURL)
    #expect(try Data(contentsOf: log.fileURL).isEmpty)
}

@MainActor @Test func stopWithRunningBackgroundTaskKeepsThePaneBusy() throws {
    let log = HookEventLog(fileURL: try makeTempDir().appendingPathComponent("events"))
    log.reset()
    let tracker = AttentionTracker(), pane = PaneID(), project = UUID()
    tracker.register(pane, kind: .claude, project: project)
    try runHook("UserPromptSubmit", pane: pane, events: log.fileURL)

    // Payloads as Claude Code 2.1.319 sends them; a quoted lookalike in the message must not count.
    let running = #"{"hook_event_name":"Stop","background_tasks":[{"id":"b1","type":"shell","status":"running"}]}"#
    try runHook("Stop", pane: pane, events: log.fileURL, payload: running)
    #expect(applyNew(log, to: tracker) == [false])
    #expect(tracker.state(of: project) == .busy)

    let done = #"{"hook_event_name":"Stop","last_assistant_message":"\"status\":\"running\"","background_tasks":[]}"#
    try runHook("Stop", pane: pane, events: log.fileURL, payload: done)
    #expect(applyNew(log, to: tracker) == [true])
    #expect(tracker.state(of: project) == .waiting)
}

@MainActor @Test func hookCommandsDriveTileStateThroughTheEventsFile() throws {
    let log = HookEventLog(fileURL: try makeTempDir().appendingPathComponent("dir with space/events"))
    log.reset()
    let tracker = AttentionTracker(), pane = PaneID(), project = UUID()
    tracker.register(pane, kind: .claude, project: project)

    try runHook("UserPromptSubmit", pane: pane, events: log.fileURL)
    #expect(applyNew(log, to: tracker) == [false])
    #expect(tracker.state(of: project) == .busy)

    try runHook("Stop", pane: pane, events: log.fileURL)
    #expect(applyNew(log, to: tracker) == [true])
    #expect(tracker.state(of: project) == .waiting)
}
