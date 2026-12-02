import MaestroCore
import SwiftUI

/// What the Janitor page shows, and whether it is in view; the bar reads it for the mark of the Janitor tile (KTD7).
/// It also keeps the list and the summary per issue up to date in the background (KTD15).
@MainActor @Observable final class JanitorState {
    private static let interval: Duration = .seconds(15 * 60)

    var isShown = false
    /// The open issues of the last round that succeeded; nil before the first one and after a failed one of the page.
    private(set) var issues: [JanitorIssue]?
    /// What is wrong and what HP has to do, by the number of the issue (R102).
    private(set) var summaries: [String: JanitorSummary]
    private(set) var isLoading = false
    /// Why the last round gave no list, as one line (R88).
    private(set) var loadError: String?
    /// What the last action on the page has to tell, until the next action (KTD11).
    var message: String?
    /// The issues whose closing or opening runs; their rows ignore clicks.
    private(set) var busy: Set<String> = []

    private let info: ProjectInfoStore
    private let supportFolder: URL
    private let find: () async throws -> JanitorClient
    private var client: JanitorClient?
    private var claude: LockedClaude?
    /// Counts the rounds, so a late answer of an earlier round never overwrites a newer one.
    private var round = 0
    private var timer: Task<Void, Never>?
    /// The round that writes the missing summaries; there is never a second one (KTD15).
    private var summarising: Task<Void, Never>?

    init(info: ProjectInfoStore, supportFolder: URL, find: @escaping () async throws -> JanitorClient) {
        (self.info, self.supportFolder, self.find) = (info, supportFolder, find)
        summaries = JanitorSummary.read(in: supportFolder)
    }

    /// Reads the list now and every 15 minutes from here on (R84).
    func start() {
        timer = Task {
            while !Task.isCancelled {
                await load(inBackground: true)
                try? await Task.sleep(for: Self.interval)
            }
        }
    }

    /// Ends the background work; a running `claude` call ends with it.
    func stop() {
        timer?.cancel()
        summarising?.cancel()
    }

    /// Puts the page in view with a fresh list (R84); the message of the previous visit goes.
    func open() {
        isShown = true
        message = nil
        Task { await load() }
    }

    /// Reads the list; the rows of the previous round stay in view meanwhile. A background round that fails
    /// leaves a list that is there in place.
    func load(inBackground: Bool = false) async {
        round += 1
        let current = round
        isLoading = true
        let outcome: Result<[JanitorIssue], any Error>
        do {
            outcome = .success(try await janitor().list())
        } catch {
            outcome = .failure(error)
        }
        guard current == round else { return }
        isLoading = false
        switch outcome {
        case .success(let loaded): (issues, loadError) = (loaded, nil)
        case .failure where inBackground && issues != nil: return
        case .failure(let error): (issues, loadError) = (nil, error.localizedDescription)
        }
        guard let issues else { return }
        // An issue that left the list was closed elsewhere (KTD12).
        info.issuesLoaded(issues.map(\.id))
        let kept = JanitorSummary.pruned(summaries, to: issues)
        if kept.count != summaries.count {
            summaries = kept
            JanitorSummary.write(kept, in: supportFolder)
        }
        summarise()
    }

    /// Writes the missing summaries one issue at a time, each stored and shown at once (R103).
    private func summarise() {
        guard summarising == nil else { return }
        summarising = Task {
            defer { summarising = nil }
            // Without `claude` or `janitor` there is nothing to try; the next load starts a new round.
            guard let claude = await lockedClaude(), let client = try? await janitor() else { return }
            var failed: Set<String> = []
            // Asks the list again after every issue, so a load during the round is picked up; a failed issue waits for the next round.
            while !Task.isCancelled, let issue = JanitorSummary.pending(issues ?? [], summaries: summaries)
                .first(where: { !failed.contains($0.id) }) {
                let summary = await JanitorSummary.make(for: issue, client: client, claude: claude)
                guard !Task.isCancelled else { return }
                guard let summary else {
                    failed.insert(issue.id)
                    continue
                }
                // The issue may have left the list while its summary was made.
                guard issues?.contains(where: { $0.id == issue.id }) == true else { continue }
                summaries[issue.id] = summary
                JanitorSummary.write(summaries, in: supportFolder)
            }
        }
    }

    /// The locked-down `claude`, searched once and again after a failed search.
    private func lockedClaude() async -> LockedClaude? {
        if claude == nil {
            claude = await SummaryWriter.claudePath(run: Subprocess.run)
                .map { LockedClaude(supportFolder: supportFolder, claudePath: $0) }
        }
        return claude
    }

    /// Marks an issue as busy for an action on it and clears the old message; false when one already runs.
    func begin(_ id: String) -> Bool {
        guard busy.insert(id).inserted else { return false }
        message = nil
        return true
    }

    func end(_ id: String) { busy.remove(id) }

    /// Closes an issue without asking (R97), tells what went wrong and reads the list again.
    func close(_ id: String) {
        guard begin(id) else { return }
        Task {
            let outcome = await closeIssue(id)
            end(id)
            message = outcome.message
            await load()
        }
    }

    /// Closes an issue through the CLI; a missing CLI is a result that is not closed. Never changes the page.
    func closeIssue(_ id: String) async -> JanitorCloseResult {
        do {
            return try await janitor().close(id)
        } catch {
            return JanitorCloseResult(id: id, closed: false, error: error.localizedDescription)
        }
    }

    /// One issue as the HTML document of its mail; nil when Janitor does not give it.
    func html(_ id: String) async -> String? { try? await janitor().html(id) }

    /// The client, searched once and again after a failed search.
    private func janitor() async throws -> JanitorClient {
        if let client { return client }
        let found = try await find()
        client = found
        return found
    }
}

extension JanitorCloseResult {
    /// The line for HP when closing failed (R97) or the mail stayed (R99); nil when all went well.
    var message: String? {
        if !closed { return "Issue \(id) is niet gesloten: \(error)" }
        return mail == "failed" ? "mail niet weggegooid: \(warning)" : nil
    }
}

/// The page with the open Janitor issues, in the place of the strip and the panes (R83). Every colour follows
/// the appearance of the view, so the page reads in light and in dark.
struct JanitorPageView: View {
    private static let red = adaptive(light: "#CF222E", dark: "#FF7B72")
    private static let teal = adaptive(light: "#0F766E", dark: "#35C2B1")
    private static let purple = adaptive(light: "#8250DF", dark: "#A371F7")
    private static let line = Color(nsColor: .separatorColor)
    /// The widest the text of the list gets, so a line stays readable in a wide window.
    private static let readingWidth: CGFloat = 900

    let state: JanitorState
    unowned let actions: MainWindowController

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                notices
                if let issues = state.issues {
                    let groups = JanitorIssue.groups(issues)
                    group("Fouten", Self.red, groups.errors, empty: "Geen fouten open")
                    group("Security", Self.purple, groups.security, empty: "Geen security-issues open").padding(.top, 24)
                }
            }
            .frame(maxWidth: Self.readingWidth, alignment: .leading)
            .padding(.horizontal, 24)
            .padding(.vertical, 16)
            .frame(maxWidth: .infinity, alignment: .topLeading)
        }
        .font(.system(size: 14))
        .foregroundStyle(.primary)
        .background(Color(nsColor: .textBackgroundColor))
    }

    /// The lines above the list: what the last action said, why there is no list, that it loads or that nothing is open.
    private var notices: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach([state.message, state.loadError].compactMap { $0 }, id: \.self) { text in
                Text(text).foregroundStyle(Self.red).lineLimit(1).truncationMode(.tail).help(text)
            }
            // Always one line high, so the list does not jump when loading ends.
            Text(state.isLoading ? "Laden…" : state.issues?.isEmpty == true ? "Er staat niets open." : "")
                .foregroundStyle(.secondary)
                .frame(height: 20)
        }
    }

    /// One heading with the number of issues behind it and its rows, or one gray line without issues.
    private func group(_ title: String, _ color: Color, _ issues: [JanitorIssue], empty: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(title).font(.system(size: 16, weight: .semibold)).foregroundStyle(color)
                Text("\(issues.count)").font(.system(size: 14)).monospacedDigit().foregroundStyle(.secondary)
            }
            .padding(.bottom, 8)
            Rectangle().fill(Self.line).frame(height: 1)
            if issues.isEmpty {
                Text(empty).foregroundStyle(.secondary).padding(.vertical, 10)
            }
            ForEach(issues) { issue in
                IssueRow(issue: issue, summary: state.summaries[issue.id], isBusy: state.busy.contains(issue.id),
                         open: { actions.openIssue(issue) }, close: { state.close(issue.id) })
            }
        }
    }

    /// One issue in two layers under its line of facts: what is wrong, and after an arrow what HP has to do (R104).
    /// Clickable over its whole width, lit under the pointer, with the close button at the end of the facts.
    private struct IssueRow: View {
        /// How far the light under the pointer reaches outside the text, into the margin of the page.
        private static let inset: CGFloat = 10
        /// The number and the project stand out from the other facts.
        private static let titleFont = Font.system(size: 15, weight: .semibold)

        let issue: JanitorIssue
        let summary: JanitorSummary?
        let isBusy: Bool
        let open: () -> Void
        let close: () -> Void
        @State private var isHovered = false
        @State private var isCloseHovered = false

        var body: some View {
            VStack(alignment: .leading, spacing: 5) {
                facts
                // Without a summary the subject of Janitor stands in (R104).
                Text(summary?.description ?? issue.shortDescription)
                    .fixedSize(horizontal: false, vertical: true)
                if let action = summary?.action, !action.isEmpty {
                    // Two texts side by side, so a wrapped line starts under the text and not under the arrow.
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text("→")
                        Text(action).fixedSize(horizontal: false, vertical: true)
                    }
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Self.inset)
            .padding(.vertical, 10)
            .background(RoundedRectangle(cornerRadius: 6).fill(Color.primary.opacity(isHovered && !isBusy ? 0.05 : 0)))
            .opacity(isBusy ? 0.5 : 1)
            .contentShape(Rectangle())
            .onHover { isHovered = $0 }
            .onTapGesture(perform: open)
            .padding(.horizontal, -Self.inset)
            .overlay(alignment: .bottom) { Rectangle().fill(JanitorPageView.line.opacity(0.6)).frame(height: 1) }
        }

        /// The number, the project or the severity with the place of the finding, the status, the date and the close button.
        private var facts: some View {
            HStack(alignment: .center, spacing: 8) {
                Text("#\(issue.id)").monospacedDigit().font(Self.titleFont).foregroundStyle(.primary)
                if issue.isSecurity {
                    if !issue.severity.isEmpty { severity }
                    // Where the finding is, else the project.
                    Text(issue.findingPath.isEmpty ? issue.project : Self.tail(of: issue.findingPath))
                        .font(Self.titleFont)
                        .foregroundStyle(JanitorPageView.teal)
                        .truncationMode(.head)
                        .help(issue.findingPath)
                } else {
                    Text(issue.project).font(Self.titleFont).foregroundStyle(JanitorPageView.teal)
                }
                Spacer(minLength: 12)
                // 'awaiting-user' waits for HP, so it stands out from 'open'.
                Text(issue.status)
                    .foregroundStyle(issue.status == "awaiting-user" ? AnyShapeStyle(Color.accentColor) : AnyShapeStyle(.secondary))
                    .layoutPriority(1)
                Text(JanitorPageView.updatedText(issue.updated)).frame(width: 52, alignment: .trailing).layoutPriority(1)
                Group {
                    if isBusy {
                        ProgressView().controlSize(.small).scaleEffect(0.7)
                    } else {
                        // A button takes its own click, so closing never opens the issue.
                        Button(action: close) {
                            Image(systemName: "xmark.circle").font(.system(size: 14))
                                .foregroundStyle(isCloseHovered ? .primary : .secondary)
                        }
                        .buttonStyle(.plain)
                        .focusable(false)
                        .onHover { isCloseHovered = $0 }
                        .help("Issue \(issue.id) sluiten")
                    }
                }
                .frame(width: 20, height: 16)
            }
            .font(.system(size: 12.5))
            .foregroundStyle(.secondary)
            .lineLimit(1)
        }

        /// The severity as a small label in its own colour.
        private var severity: some View {
            let color = Self.color(ofSeverity: issue.severity)
            return Text(issue.severity.uppercased())
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(color)
                .padding(.horizontal, 6)
                .padding(.vertical, 1.5)
                .background(Capsule().fill(color.opacity(0.14)))
                .fixedSize()
        }

        /// The last two parts of a path, enough to recognise the file on one line.
        private static func tail(of path: String) -> String {
            path.split(separator: "/").suffix(2).joined(separator: "/")
        }

        private static func color(ofSeverity severity: String) -> Color {
            switch severity {
            case "critical": JanitorPageView.red
            case "high": adaptive(light: "#BC4C00", dark: "#F0883E")
            case "medium": adaptive(light: "#9A6700", dark: "#D29922")
            default: adaptive(light: "#6E7781", dark: "#9198A1")
            }
        }
    }

    /// A colour with its own value in light and in dark.
    private static func adaptive(light: String, dark: String) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            NSColor(Color(hex: appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light))
        })
    }

    /// 'Last updated' of Janitor (`2026-11-22T15:20`): the time for today, else the day and the month.
    static func updatedText(_ updated: String, now: Date = .now) -> String {
        let parts = updated.split(separator: "T", maxSplits: 1)
        let day = parts[0].split(separator: "-").compactMap { Int($0) }
        guard parts.count == 2, day.count == 3 else { return updated }
        let today = Calendar.current.dateComponents([.year, .month, .day], from: now)
        if day == [today.year, today.month, today.day] { return String(parts[1].prefix(5)) }
        guard let date = Calendar.current.date(from: DateComponents(year: day[0], month: day[1], day: day[2])) else {
            return String(parts[0])
        }
        return date.formatted(Date.FormatStyle(locale: Locale(identifier: "nl_NL")).day().month(.abbreviated))
    }
}
