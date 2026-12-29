import CryptoKit
import Foundation

/// Reads a choice dialog of Claude Code from the screen rows of a pane, and decides what a phone action does there.
/// All knowledge of the screen layout (docs/architecture.md, 'Choices on screen') lives in this file.
public enum ChoiceScreen {
    /// What the screen of a Claude pane shows.
    public enum Reading: Equatable, Sendable {
        case nothing
        /// Options the phone shows as buttons; `freeTextKey` moves the selection to the free-text field, nil without one.
        case choice(PhoneChoice, freeTextKey: String?)
        /// A dialog the phone does not read as a choice; it shows the screen text with keys.
        case answerOnMac
        case trustDialog
        /// The settings panel of `/usage`, `/status` or `/config`: its screen text, with one button that closes it.
        case panel(String)
    }

    /// The one button of the settings panel; Esc closes it.
    public static let panelChoice = PhoneChoice(question: "", labels: ["Sluiten"],
                                                fingerprint: fingerprint(question: "panel", labels: ["Sluiten"]), freeText: false)

    /// What the phone asks for.
    public enum Action: Equatable, Sendable {
        case text, command, choose(Int)
        /// No text: only Enter, which sends what stands on the prompt of Claude.
        case enter
        /// On to the next step of a question with check boxes.
        case next
        /// One key from the view with screen text and keys.
        case key(PhoneKey)

        /// Text from the phone: empty is only Enter; a leading `/` is a slash command, but only for Claude; a shell
        /// gets it as a line.
        public init(text: String, in kind: PaneKind) {
            self = text.isEmpty ? .enter : kind == .claude && text.hasPrefix("/") ? .command : .text
        }
    }

    /// What happens with an action.
    public enum Decision: Equatable, Sendable {
        /// Send the text or command as is.
        case send
        /// Send these keys; they pick the option.
        case keys(String)
        /// Send `key`, then paste the text and Enter.
        case freeText(key: String)
        /// The pane or its screen changed since the phone showed it (409).
        case conflict
        case refuse
    }

    /// Reads the rows of the live screen, top to bottom.
    public static func read(_ screen: [String]) -> Reading {
        let rows = screen.map { String($0.reversed().drop(while: \.isWhitespace).reversed()) }
        let trimmed = rows.map { $0.trimmingCharacters(in: .whitespaces) }
        if trimmed.contains(where: { $0.hasSuffix("Yes, I trust this folder") }) { return .trustDialog }
        // The tab bar of the settings panel, with no prompt below it: the panel is still open.
        if let bar = trimmed.lastIndex(where: { $0.split(separator: " ") == ["Settings", "Status", "Config", "Usage", "Stats"] }),
           !rows[bar...].contains(where: isSeparator) {
            return panel(Array(rows[bar...]))
        }
        // Only a review that still ends the screen: not one above a live question, nor that line in the chat.
        if let start = trimmed.lastIndex(of: "Review your answers"), trimmed[start...].contains("Ready to submit your answers?"),
           !trimmed[start...].contains(where: { $0.hasPrefix("Enter to select") }) {
            return review(Array(rows[start...]), bar: trimmed[..<start].last { $0.hasPrefix("←") } ?? "")
        }
        if let footer = trimmed.lastIndex(where: { $0.hasPrefix("Enter to select") }) { return askUserQuestion(Array(rows[..<footer])) }
        if let line = rows.lastIndex(where: isSeparator) { return planApproval(Array(rows[line...])) }
        return .nothing
    }

    /// The keys that pick option `index` at once: its digit.
    public static func keys(forOption index: Int) -> String { String(index + 1) }

    /// Stable hash of a question and its labels.
    public static func fingerprint(question: String, labels: [String]) -> String {
        SHA256.hash(data: Data(([question] + labels).joined(separator: "\n").utf8)).map { String(format: "%02x", $0) }.joined()
    }

    /// Decides an action on a pane from what the phone showed and what is there now (`paneNow` nil: the slot is empty).
    public static func decide(
        paneThen: PaneID, paneNow: PaneID?, fingerprintThen: String?, screen: Reading,
        hasSession: Bool, kind: PaneKind, action: Action
    ) -> Decision {
        guard paneThen == paneNow else { return .conflict }
        if kind == .shell { return action == .text ? .send : .refuse }
        // Keys go to anything but a plain prompt with a session, where an Enter or Esc would only do harm (KTD2).
        if case let .key(key) = action { return hasSession && screen == .nothing ? .refuse : .keys(key.bytes) }
        guard hasSession else { return .refuse }
        // Only for a plain prompt: in a dialog the Enter would pick the option that is selected.
        if action == .enter, screen != .nothing { return .refuse }
        switch screen {
        case .trustDialog, .answerOnMac:
            return .refuse
        case .panel:
            return fingerprintThen == panelChoice.fingerprint && action == .choose(0) ? .keys("\u{1b}") : .conflict
        case let .choice(choice, freeTextKey):
            guard fingerprintThen == choice.fingerprint else { return .conflict }
            switch action {
            case .text: return freeTextKey.map { .freeText(key: $0) } ?? .refuse
            case .command: return .conflict
            case .enter, .key: return .refuse
            case let .choose(index): return choice.labels.indices.contains(index) ? .keys(keys(forOption: index)) : .refuse
            // Tab ends a question with check boxes, also the last one (docs/architecture.md, 'Tab ends a multi-select question').
            case .next: return choice.checked == nil ? .conflict : .keys(PhoneKey.tab.bytes)
            }
        case .nothing:
            switch action {
            case .choose, .next: return .conflict
            default: return fingerprintThen == nil ? .send : .conflict
            }
        }
    }

    // MARK: - Layout

    /// The rows of the panel without the indent they share and without blank rows at the end.
    private static func panel(_ rows: [String]) -> Reading {
        let rows = rows.reversed().drop { $0.isEmpty }.reversed()
        let indent = rows.filter { !$0.isEmpty }.map { $0.prefix(while: { $0 == " " }).count }.min() ?? 0
        return .panel(rows.map { shortBar(String($0.dropFirst(indent))) }.joined(separator: "\n"))
    }

    /// A usage bar of 50 columns as one of 20, so its percentage fits on a phone: `███▌   7% used`.
    private static func shortBar(_ row: String) -> String {
        guard let match = row.wholeMatch(of: #/[█▏▎▍▌▋▊▉]*\s+(\d+)% used/#), let percent = Int(match.1) else { return row }
        let bar = String(repeating: "█", count: min((percent + 2) / 5, 20))
        return bar.padding(toLength: 20, withPad: " ", startingAt: 0) + "  \(percent)% used"
    }

    private struct Option {
        var number: Int
        var label: String
        var column: Int
        var end: Int
        var described = false
    }

    /// The rows above the `Enter to select` footer: a header row, the question, the options. With several questions
    /// the header row is a tab bar, and the tab on screen is the first unanswered one: as text the bar does not show
    /// which tab is active, only its colour does.
    private static func askUserQuestion(_ rows: [String]) -> Reading {
        guard let header = rows.lastIndex(where: { row in ["☐", "☒", "←"].contains { row.trimmingCharacters(in: .whitespaces).hasPrefix($0) } })
        else { return .answerOnMac }
        let tabs = rows[header].contains("Submit") ? tabs(rows[header]) : []
        let step = tabs.firstIndex { !$0.answered }.map { "Vraag \($0 + 1) van \(tabs.count) · \(tabs[$0].header)" }
        var (question, options) = parse(rows[(header + 1)...])
        // A question with check boxes: `[ ]` or `[✔]` before each label up to `Type something`, not before `Chat about this`.
        let ticks = options.prefix { $0.label.hasPrefix("[ ] ") || $0.label.hasPrefix("[✔] ") }.map { $0.label.hasPrefix("[✔]") }
        for index in ticks.indices { options[index].label.removeFirst(4) }
        guard let free = options.firstIndex(where: { $0.label.hasPrefix("Type something") }) else { return .answerOnMac }
        guard !ticks.isEmpty else { return choice(question, Array(options[..<free]), free: options[free], step: step) }
        // No free text and no step: the free-text field does not take a paste plus Enter, and a tick changes the tab bar.
        guard free < ticks.count else { return .answerOnMac }
        return choice(question, Array(options[..<free]), free: nil, checked: Array(ticks[..<free]))
    }

    /// The review after the last of several questions: per question the header from the tab bar and the answer,
    /// then `Submit answers` and `Cancel` without a free-text field.
    private static func review(_ rows: [String], bar: String) -> Reading {
        let trimmed = rows.map { $0.trimmingCharacters(in: .whitespaces) }
        guard let ready = trimmed.firstIndex(of: "Ready to submit your answers?") else { return .answerOnMac }
        var answers: [String] = [], inAnswer = false
        for row in trimmed[..<ready] where !row.isEmpty {
            if row.hasPrefix("→") {
                answers.append(row.dropFirst().trimmingCharacters(in: .whitespaces))
                inAnswer = true
            } else if row.hasPrefix("●") {
                inAnswer = false
            } else if inAnswer {
                answers[answers.count - 1] += " " + row
            }
        }
        let headers = tabs(bar).map(\.header)
        guard !answers.isEmpty, headers.count == answers.count else { return .answerOnMac }
        return choice(zip(headers, answers).map { "\($0): \($1)" }.joined(separator: "\n"), parse(rows[ready...]).options, free: nil)
    }

    /// The tabs of a tab bar such as `←  ☒ Groenten  ☐ Pad  ✔ Submit  →`, without `Submit`.
    private static func tabs(_ bar: String) -> [(header: String, answered: Bool)] {
        bar.split(separator: /\s{2,}/).compactMap { tab in
            guard let mark = tab.first, mark == "☐" || mark == "☒" else { return nil }
            return (tab.dropFirst().trimmingCharacters(in: .whitespaces), mark == "☒")
        }
    }

    /// The rows from the last separator: the question that asks to proceed, then the options.
    private static func planApproval(_ rows: [String]) -> Reading {
        let (question, options) = parse(rows[...])
        guard question.contains("Would you like to proceed?") else { return permission(rows) }
        guard let free = options.firstIndex(where: { $0.label.hasPrefix("Tell Claude what to change") }) else { return .answerOnMac }
        return choice(question, options.enumerated().filter { $0.offset != free }.map(\.element), free: options[free])
    }

    /// A permission prompt for one tool: below the separator what Claude wants to do, then `Do you want to ...?` and
    /// the options, without a free-text field. The options are read from that question on, so a numbered row in a
    /// command or a file is never one. A row as wide as the pane continues on the next.
    private static func permission(_ rows: [String]) -> Reading {
        guard let start = rows.lastIndex(where: { $0.trimmingCharacters(in: .whitespaces).hasPrefix("Do you want to") })
        else { return .nothing }
        let (question, options) = parse(rows[start...])
        guard question.hasSuffix("?") else { return .nothing }
        let width = rows.map(\.count).max() ?? 0
        var asked = "", joins = false
        for row in rows[..<start] where !row.allSatisfy({ $0 == " " || $0 == "─" || $0 == "╌" }) {
            let text = row.trimmingCharacters(in: .whitespaces).trimmingPrefix("│").trimmingCharacters(in: .whitespaces)
            asked += (joins ? "" : "\n") + text
            joins = row.count == width
        }
        return choice((asked + "\n" + question).trimmingCharacters(in: .newlines), options, free: nil)
    }

    private static func choice(_ question: String, _ buttons: [Option], free: Option?, step: String? = nil,
                               checked: [Bool]? = nil) -> Reading {
        guard !question.isEmpty, !buttons.isEmpty, (buttons + [free].compactMap { $0 }).allSatisfy({ (1...9).contains($0.number) })
        else { return .answerOnMac }
        let labels = buttons.map(\.label)
        return .choice(PhoneChoice(question: question, labels: labels, fingerprint: fingerprint(question: question, labels: labels),
                                   freeText: free != nil, step: step, checked: checked),
                       freeTextKey: free.map { String($0.number) })
    }

    /// Splits rows into the question above the first numbered option and the options. A row indented to the label
    /// continues the label only when its first word could not fit on the row above (a wrap); otherwise it describes.
    private static func parse(_ rows: ArraySlice<String>) -> (question: String, options: [Option]) {
        let width = rows.map(\.count).max() ?? 0
        var question: [String] = [], options: [Option] = []
        for row in rows where !row.allSatisfy(\.isWhitespace) && !isSeparator(row) {
            if let match = row.wholeMatch(of: #/\s*(?:❯\s*)?(\d+)\.\s+(.+)/#), let number = Int(match.1) {
                options.append(Option(number: number, label: String(match.2), column: row.count - match.2.count, end: row.count))
                continue
            }
            guard var last = options.popLast() else { question.append(row.trimmingCharacters(in: .whitespaces)); continue }
            let indent = row.prefix(while: { $0 == " " }).count
            guard indent >= last.column else { options.append(last); break }
            let word = row.dropFirst(indent).prefix(while: { $0 != " " }).count
            if !last.described && indent == last.column && last.end + 1 + word > width {
                last.label += " " + row.dropFirst(indent)
                last.end = row.count
            } else {
                last.described = true
            }
            options.append(last)
        }
        return (question.joined(separator: " "), options)
    }

    private static func isSeparator(_ row: String) -> Bool {
        let trimmed = row.trimmingCharacters(in: .whitespaces)
        return !trimmed.isEmpty && trimmed.allSatisfy { $0 == "─" }
    }
}
