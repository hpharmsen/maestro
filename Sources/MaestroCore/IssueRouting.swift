import Foundation

/// Where a click on an issue leads.
public enum IssueRoute: Equatable, Sendable {
    /// The project the issue opens in.
    case project(Project)
    /// The folder a new project is made on; no project lies on or above it.
    case folder(String)
    /// Why the issue has no folder, as one line for the Janitor page.
    case unknown(String)
}

/// Which Claude pane gets the prefill of an issue.
public enum IssuePane: Equatable, Sendable {
    case top, split, bottom, full

    /// The top pane when its conversation has no turn of HP, else a new pane under the bottom one; in a full
    /// column the bottom pane when that has no turn of HP. The bottom pane is only asked when it matters.
    public static func choose(slots: Int, maxSlots: Int = PaneLayout.maxSlots, topHasTurns: Bool,
                              bottomHasTurns: @autoclosure () -> Bool) -> IssuePane {
        if !topHasTurns { return .top }
        if slots < maxSlots { return .split }
        return bottomHasTurns() ? .full : .bottom
    }
}

extension Project {
    /// The project on this path, or else the one whose folder lies nearest above it; inactive projects count.
    public static func nearest(to path: String, in projects: [Project]) -> Project? {
        guard let target = components(of: path) else { return nil }
        // The first of the longest matches wins, so two projects on one folder give the first.
        return projects.compactMap { project in components(of: project.path).map { (project, $0) } }
            .filter { target.starts(with: $0.1) }
            .reduce(nil as (Project, [String])?) { best, next in next.1.count > (best?.1.count ?? 0) ? next : best }?.0
    }

    /// The parts of an absolute path without `..` and a closing slash; whole parts are compared, so
    /// `proj/x` does not lie above `proj/xy`.
    fileprivate static func components(of path: String) -> [String]? {
        path.hasPrefix("/") ? URL(fileURLWithPath: path).standardizedFileURL.pathComponents : nil
    }
}

extension JanitorIssue {
    /// What stands in the prompt of the chosen pane: the command with the number and a space, not sent.
    public var prefill: String { Self.prefill(for: id) }

    public static func prefill(for id: String) -> String { "/janitor \(id) " }

    /// The project or the folder of the issue. The finding of a security issue goes first when it lies inside
    /// the folder of a project; else the project path of Janitor counts, which must be known and exist.
    public func route(in projects: [Project]) -> IssueRoute {
        if isSecurity, let project = Project.nearest(to: findingPath, in: projects) { return .project(project) }
        guard let parts = Project.components(of: path) else { return .unknown("Janitor kent geen folder van project \(project)") }
        let folder = NSString.path(withComponents: parts)
        guard pathExists else { return .unknown("De folder \(folder) bestaat niet") }
        return Project.nearest(to: folder, in: projects).map(IssueRoute.project) ?? .folder(folder)
    }
}
