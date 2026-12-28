import Foundation

/// Generates the Claude Code settings file that reports pane state through hooks.
public enum HookSettings {
    private static let hooks: [(event: String, matcher: String?, state: AttentionState)] = [
        ("UserPromptSubmit", nil, .busy),
        ("PostToolUse", nil, .busy),
        ("Stop", nil, .waiting),
        ("PreToolUse", "AskUserQuestion", .waiting),
        ("PermissionRequest", nil, .waiting),
        ("Notification", "idle_prompt|agent_needs_input|elicitation_dialog|permission_prompt", .waiting),
    ]

    /// Appends '<pane-id> session <session-id>' with the 'session_id' from the payload; nothing without one.
    /// A background process without a job is a spare that the daemon of Claude Code keeps ready after '/background':
    /// it inherits the pane, starts after the real job and never writes a conversation, so it reports nothing.
    private static let sessionStart =
        #"[ "$CLAUDE_CODE_SESSION_KIND" = bg ] && [ -z "$CLAUDE_JOB_DIR" ] && exit 0; "#
        + #"id=$(sed -n 's/.*"session_id" *: *"\([^"]*\)".*/\1/p' | head -n 1); "#
        + #"[ -z "$id" ] || echo "$MAESTRO_PANE session $id" >> "$MAESTRO_EVENTS""#

    /// Settings JSON with one hook per event; each appends '<pane-id> <state>' to the events file.
    /// SessionStart reports the conversation (it fires on start, resume, '/clear' and compaction).
    /// Stop reads its payload on stdin and stays silent while 'background_tasks' holds a running task.
    public static func json() throws -> Data {
        let entries = hooks.map { hook -> (String, [[String: Any]]) in
            let report = "echo \"$MAESTRO_PANE \(hook.state.rawValue)\" >> \"$MAESTRO_EVENTS\""
            // A turn that ends with background tasks still running is not finished: Claude resumes by itself.
            let command = hook.event == "Stop" ? #"grep -q '"status": *"running"' || "# + report : report
            var entry: [String: Any] = ["hooks": [["type": "command", "command": command]]]
            entry["matcher"] = hook.matcher
            return (hook.event, [entry])
        } + [("SessionStart", [["hooks": [["type": "command", "command": sessionStart]]]])]
        return try JSONSerialization.data(
            withJSONObject: ["hooks": Dictionary(uniqueKeysWithValues: entries)],
            options: [.prettyPrinted, .sortedKeys]
        )
    }
}
