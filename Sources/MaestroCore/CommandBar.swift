import Foundation
import os

/// One button of the command bar.
public struct CommandButton: Codable, Equatable, Sendable {
    public let title: String
    public let command: String
    /// The '#RRGGBB' at the end of the line: the color of the button.
    public var color: String? = nil
    /// An empty line came before this button: the bar draws a separator in front of it.
    public var separated = false
}

/// The bar of buttons under the Claude column: its text in 'commands.txt' in the support folder, and the pane a button works on.
public enum CommandBar {
    private static let log = Logger(subsystem: "Maestro", category: "CommandBar")

    /// The four lines of a first start.
    public static let defaultText = "/clear\n/hp:build\n/hp:handoff\n/hp:pickup\n"

    /// One button per line, in order: 'title=command' split on the first '=', or a line that is both; a line without a command gives none.
    /// A line may end in '#RRGGBB', the color of its button; empty lines between buttons give one separator.
    public static func parse(_ text: String) -> [CommandButton] {
        var buttons: [CommandButton] = []
        var gap = false
        for raw in text.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline) {
            var line = raw.trimmingCharacters(in: .whitespaces)
            if line.isEmpty { gap = true; continue }
            let color = colorSuffix(of: line)
            if color != nil { line.removeLast(7) }
            let parts = line.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false)
                .map { $0.trimmingCharacters(in: .whitespaces) }
            guard let title = parts.first, let command = parts.last, !command.isEmpty else { continue }
            buttons.append(CommandButton(title: title.isEmpty ? command : title, command: command, color: color,
                                         separated: gap && !buttons.isEmpty))
            gap = false
        }
        return buttons
    }

    /// The '#RRGGBB' a line ends in; nil when it ends in something else.
    private static func colorSuffix(of line: String) -> String? {
        let suffix = line.suffix(7)
        guard suffix.count == 7, suffix.first == "#", suffix.dropFirst().allSatisfy(\.isHexDigit) else { return nil }
        return String(suffix)
    }

    /// Whether a '#RRGGBB' is light enough for black text (relative luminance, sRGB weights).
    public static func isLight(_ hex: String) -> Bool {
        let value = UInt32(hex.dropFirst(), radix: 16) ?? 0
        let (r, g, b) = (Double(value >> 16 & 0xFF), Double(value >> 8 & 0xFF), Double(value & 0xFF))
        return 0.2126 * r + 0.7152 * g + 0.0722 * b > 140
    }

    /// The file that holds the text of the buttons.
    public static func fileURL(in supportFolder: URL) -> URL {
        supportFolder.appendingPathComponent("commands.txt")
    }

    /// The stored text exactly as it was written; a missing or unreadable file gives the default text.
    public static func read(in supportFolder: URL) -> String {
        let url = fileURL(in: supportFolder)
        guard FileManager.default.fileExists(atPath: url.path) else { return defaultText }
        do {
            return try String(contentsOf: url, encoding: .utf8)
        } catch {
            log.error("Unreadable \(url.path, privacy: .public): \(error)")
            return defaultText
        }
    }

    /// Writes the text atomically, creating the folder when it is missing.
    public static func write(_ text: String, in supportFolder: URL) {
        let url = fileURL(in: supportFolder)
        do {
            try FileManager.default.createDirectory(at: supportFolder, withIntermediateDirectories: true)
            try Data(text.utf8).write(to: url, options: .atomic)
        } catch {
            log.error("Could not save \(url.path, privacy: .public): \(error)")
        }
    }

    /// The index of the Claude pane a button works on; nil without Claude panes.
    public static func activePane(focused: PaneRef?, lastUsed: Int?, count: Int) -> Int? {
        guard count > 0 else { return nil }
        if let focused, focused.kind == .claude { return focused.index }
        if let lastUsed, lastUsed < count { return lastUsed }
        return 0
    }
}
