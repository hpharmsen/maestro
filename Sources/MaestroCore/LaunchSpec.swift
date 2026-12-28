import Foundation

/// Program, arguments, environment and folder for one pane start.
public struct LaunchSpec: Equatable, Sendable {
    /// How a Claude pane starts: its remembered conversation, the last one of the folder, or a fresh one.
    public enum ClaudeStart: Equatable, Sendable {
        case resume(String), continueLast, fresh
    }

    /// Resumes the last conversation; without one `--continue` exits with an error, so a fresh session follows.
    public static let claudeCommand = claudeCommand(for: .continueLast)

    /// The Claude command for a start; a vanished conversation or a session id that is no UUID gives a fresh one.
    public static func claudeCommand(for start: ClaudeStart) -> String {
        let flags = "claude --permission-mode auto", settings = "--settings \"$MAESTRO_SETTINGS\""
        let fresh = "\(flags) \(settings)"
        switch start {
        case .resume(let id) where UUID(uuidString: id) != nil: return "\(flags) --resume \(id) \(settings) || exec \(fresh)"
        case .continueLast: return "\(flags) --continue \(settings) || exec \(fresh)"
        default: return "exec \(fresh)"
        }
    }

    public let pane = PaneID()
    public let kind: PaneKind
    public let executable: String
    public let args: [String]
    /// 'KEY=VALUE' entries; nothing else of the app's environment reaches the pane.
    public let environment: [String]
    public let directory: String

    public init(kind: PaneKind, projectPath: String, eventsPath: String, settingsPath: String,
                start: ClaudeStart = .continueLast, base: [String: String] = ProcessInfo.processInfo.environment) {
        let shell = base["SHELL"] ?? "/bin/zsh"
        self.kind = kind
        directory = projectPath
        // Claude runs through an interactive login shell so PATH comes from ~/.zshrc.
        executable = kind == .shell ? shell : "/bin/zsh"
        args = kind == .shell ? ["-l"] : ["-lic", Self.claudeCommand(for: start)]
        environment = [
            "HOME=\(base["HOME"] ?? NSHomeDirectory())",
            "USER=\(base["USER"] ?? NSUserName())",
            "SHELL=\(shell)",
            "LANG=en_US.UTF-8",
            "TERM=xterm-256color",
            "COLORTERM=truecolor",
            "MAESTRO_PANE=\(pane.rawValue)",
            "MAESTRO_EVENTS=\(eventsPath)",
            "MAESTRO_SETTINGS=\(settingsPath)",
            // An arrow left on an empty prompt would move the session to the background daemon, out of the pane.
            "CLAUDE_CODE_DISABLE_AGENT_VIEW=1",
        ]
    }

    /// A path from the pane's output as an absolute path, when it names a file; relative paths start in the pane's folder.
    public func resolvedLink(_ link: String) -> String {
        for candidate in [link, Self.withoutSentenceEnd(link)] where !candidate.isEmpty {
            let expanded = (candidate as NSString).expandingTildeInPath
            let path = expanded.hasPrefix("/") ? expanded : (directory as NSString).appendingPathComponent(expanded)
            // A source location such as 'main.swift:12:4' stays on the link but is not part of the file name.
            let file = path.replacing(/:[0-9]+(:[0-9]+)?$/, with: "")
            if FileManager.default.fileExists(atPath: file) { return path }
        }
        return link
    }

    /// A link from a Claude pane as a slash command with its arguments ('/hp:build docs/plan.md'); nil for anything else.
    public func slashCommand(_ link: String) -> String? {
        let command = Self.withoutSentenceEnd(link)
        // '/tmp' has the shape of a command too, so a name that exists as a file stays a file.
        guard kind == .claude, let name = command.prefixMatch(of: /\/[a-z][\w:-]*(?= |$)/),
              !FileManager.default.fileExists(atPath: String(name.output)) else { return nil }
        return command
    }

    /// A link to a file that can run, as an absolute path quoted for the shell; nil for anything else.
    public func executableCommand(_ link: String) -> String? {
        // './run.sh' resolves to 'folder/./run.sh'.
        let path = (resolvedLink(link) as NSString).standardizingPath
        var isDirectory: ObjCBool = false
        guard path.hasPrefix("/"), FileManager.default.fileExists(atPath: path, isDirectory: &isDirectory),
              !isDirectory.boolValue, FileManager.default.isExecutableFile(atPath: path) else { return nil }
        return path.wholeMatch(of: /[\w\/.+-]+/) != nil ? path : "'" + path.replacing("'", with: "'\\''") + "'"
    }

    /// The link detection takes the full stop of a sentence along: 'see docs/notes.md.'
    private static func withoutSentenceEnd(_ link: String) -> String {
        link.replacing(/[.,;:!?]+$/, with: "")
    }
}
