import MaestroCore
import SwiftUI

/// What the Janitor page shows, and whether it is in view; the bar reads it for the mark of the Janitor tile (KTD7).
@MainActor @Observable final class JanitorState {
    var isShown = false
    /// The open issues of the last round that succeeded; nil before the first one and after a failed one.
    private(set) var issues: [JanitorIssue]?
    private(set) var isLoading = false
    /// Why the last round gave no list, as one line (R88).
    private(set) var loadError: String?
    /// What the last action on the page has to tell, until the next action (KTD11).
    var message: String?
    /// The issues whose closing or opening runs; their rows ignore clicks.
    private(set) var busy: Set<String> = []

    private let info: ProjectInfoStore
    private let find: () async throws -> JanitorClient
    private var client: JanitorClient?
    /// Counts the rounds, so a late answer of an earlier round never overwrites a newer one.
    private var round = 0

    init(info: ProjectInfoStore, find: @escaping () async throws -> JanitorClient) {
        (self.info, self.find) = (info, find)
    }

    /// Puts the page in view with a fresh list (R84); the message of the previous visit goes.
    func open() {
        isShown = true
        message = nil
        Task { await load() }
    }

    /// Reads the list; the rows of the previous round stay in view meanwhile.
    func load() async {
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
        issues = try? outcome.get()
        if case .failure(let error) = outcome { loadError = error.localizedDescription } else { loadError = nil }
        // An issue that left the list was closed elsewhere (KTD12).
        if let issues { info.issuesLoaded(issues.map(\.id)) }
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

/// The page with the open Janitor issues, in the place of the strip and the panes (R83).
struct JanitorPageView: View {
    private static let ink = Color(hex: "#24292F")
    private static let gray = Color(hex: "#6E7781")
    private static let red = Color(hex: "#CF222E")
    private static let line = Color(hex: "#D0D7DE")

    let state: JanitorState
    unowned let actions: MainWindowController

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                notices
                if let issues = state.issues {
                    let groups = JanitorIssue.groups(issues)
                    group("Fouten", groups.errors, empty: "Geen fouten open")
                    group("Security", groups.security, empty: "Geen security-issues open")
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .topLeading)
        }
        .font(.system(size: 12))
        .foregroundStyle(Self.ink)
        .background(Color.white)
        .environment(\.colorScheme, .light)
    }

    /// The lines above the list: what the last action said, why there is no list, that it loads or that nothing is open.
    private var notices: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach([state.message, state.loadError].compactMap { $0 }, id: \.self) { text in
                Text(text).foregroundStyle(Self.red).lineLimit(1).truncationMode(.tail).help(text)
            }
            // Always one line high, so the list does not jump when loading ends.
            Text(state.isLoading ? "Laden…" : state.issues?.isEmpty == true ? "Er staat niets open." : "")
            .foregroundStyle(Self.gray)
            .frame(height: IssueRow.height)
        }
    }

    /// One heading with its rows, or one gray line without issues.
    @ViewBuilder private func group(_ title: String, _ issues: [JanitorIssue], empty: String) -> some View {
        Text(title)
            .font(.system(size: 13, weight: .semibold))
            .padding(.top, 10)
            .padding(.bottom, 4)
        Rectangle().fill(Self.line).frame(height: 1)
        if issues.isEmpty {
            Text(empty).foregroundStyle(Self.gray).frame(height: IssueRow.height).padding(.horizontal, IssueRow.inset)
        }
        ForEach(issues) { issue in
            IssueRow(issue: issue, isBusy: state.busy.contains(issue.id),
                     open: { actions.openIssue(issue) }, close: { state.close(issue.id) })
        }
    }

    /// One issue: clickable over its whole width, lit under the pointer, with the close button at the end.
    private struct IssueRow: View {
        static let height: CGFloat = 24
        static let inset: CGFloat = 6

        let issue: JanitorIssue
        let isBusy: Bool
        let open: () -> Void
        let close: () -> Void
        @State private var isHovered = false

        var body: some View {
            HStack(spacing: 12) {
                Text(issue.id).monospacedDigit().frame(width: 48, alignment: .leading)
                if issue.isSecurity {
                    Text(issue.severity).foregroundStyle(Self.color(ofSeverity: issue.severity))
                        .frame(width: 60, alignment: .leading)
                    // Where the finding is, else the project.
                    Text(issue.findingPath.isEmpty ? issue.project : issue.findingPath)
                        .truncationMode(.head)
                        .frame(width: 240, alignment: .leading)
                } else {
                    Text(issue.project).frame(width: 140, alignment: .leading)
                }
                Text(issue.shortDescription).frame(maxWidth: .infinity, alignment: .leading)
                Text(issue.status).foregroundStyle(JanitorPageView.gray).frame(width: 90, alignment: .leading)
                Text(JanitorPageView.updatedText(issue.updated)).foregroundStyle(JanitorPageView.gray)
                    .frame(width: 60, alignment: .trailing)
                Group {
                    if isBusy {
                        ProgressView().controlSize(.small).scaleEffect(0.7)
                    } else {
                        // A button takes its own click, so closing never opens the issue.
                        Button(action: close) { Image(systemName: "xmark.circle") }
                            .buttonStyle(.borderless)
                            .focusable(false)
                            .help("Issue \(issue.id) sluiten")
                    }
                }
                .frame(width: 20)
            }
            .lineLimit(1)
            .padding(.horizontal, Self.inset)
            .frame(height: Self.height)
            .background(isHovered && !isBusy ? Color(hex: "#F6F8FA") : .clear)
            .opacity(isBusy ? 0.5 : 1)
            .contentShape(Rectangle())
            .onHover { isHovered = $0 }
            .onTapGesture(perform: open)
            .overlay(alignment: .bottom) { Rectangle().fill(JanitorPageView.line.opacity(0.5)).frame(height: 1) }
        }

        private static func color(ofSeverity severity: String) -> Color {
            switch severity {
            case "critical": JanitorPageView.red
            case "high": Color(hex: "#BC4C00")
            case "medium": Color(hex: "#9A6700")
            case "low": JanitorPageView.gray
            default: JanitorPageView.ink
            }
        }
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
