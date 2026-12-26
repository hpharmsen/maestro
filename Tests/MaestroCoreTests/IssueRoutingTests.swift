import Foundation
import Testing
@testable import MaestroCore

// MARK: - Helpers

private func project(_ name: String, _ path: String) -> Project { Project(name: name, path: path, color: "#336699") }

private func issue(path: String = "/tmp/proj/voorbeeld", pathExists: Bool = true, source: String = "justlog",
                   findingPath: String = "") -> JanitorIssue {
    JanitorIssue(id: "00364", project: "voorbeeld", source: source, status: "open", path: path, pathExists: pathExists,
                 severity: source == "security" ? "high" : "", findingPath: findingPath)
}

private let outer = project("Proj", "/tmp/proj"), klanten = project("Klanten", "/tmp/proj/klanten")
private let voorbeeld = project("Voorbeeld", "/tmp/proj/voorbeeld")

// MARK: - The project of a folder

@Test func projectOnTheFolderOfTheIssueIsTheRoute() {
    #expect(issue().route(in: [klanten, voorbeeld]) == .project(voorbeeld))
}

@Test func projectOnTheFolderAboveIsTheRoute() {
    #expect(issue(path: "/tmp/proj/klanten/sub").route(in: [voorbeeld, klanten]) == .project(klanten))
}

@Test func projectOnTheFolderItselfWinsOverTheOneAbove() {
    let sub = project("Sub", "/tmp/proj/klanten/sub")
    #expect(issue(path: "/tmp/proj/klanten/sub").route(in: [klanten, sub]) == .project(sub))
    #expect(issue(path: "/tmp/proj/klanten/sub").route(in: [sub, klanten]) == .project(sub))
}

@Test func nearestOfTwoProjectsAboveTheFolderWins() {
    #expect(issue(path: "/tmp/proj/klanten/sub/diep").route(in: [outer, klanten]) == .project(klanten))
    #expect(issue(path: "/tmp/proj/klanten/sub/diep").route(in: [klanten, outer]) == .project(klanten))
}

@Test func withoutProjectOnOrAboveTheFolderTheRouteIsTheFolder() {
    #expect(issue().route(in: []) == .folder("/tmp/proj/voorbeeld"))
    #expect(issue().route(in: [klanten, project("Diep", "/tmp/proj/voorbeeld/diep")]) == .folder("/tmp/proj/voorbeeld"))
}

@Test func withoutProjectOnTheFolderTheProjectWithTheNameOfJanitorIsTheRoute() {
    // Janitor keeps the issues of a project in a folder that is not the folder of the project itself.
    let named = project("VOORBEELD", "/tmp/elders/voorbeeld")
    #expect(issue(path: "/tmp/inbox").route(in: [klanten, named]) == .project(named))
    #expect(issue(path: "/tmp/inbox", source: "security", findingPath: "/tmp/los/bestand").route(in: [klanten, named])
        == .project(named))
}

@Test func projectOnTheFolderWinsOverTheOneWithTheName() {
    let named = project("voorbeeld", "/tmp/elders/voorbeeld"), onFolder = project("Inbox", "/tmp/inbox")
    #expect(issue(path: "/tmp/inbox").route(in: [named, onFolder]) == .project(onFolder))
}

@Test func folderWhoseNameOnlyStartsTheSameIsNoMatch() {
    #expect(issue(path: "/tmp/proj/xy").route(in: [project("X", "/tmp/proj/x")]) == .folder("/tmp/proj/xy"))
}

@Test(arguments: ["/tmp/proj/voorbeeld/", "/tmp/proj/klanten/../voorbeeld", "/tmp/proj/./voorbeeld"])
func pathMatchesAfterStandardising(path: String) {
    #expect(issue(path: path).route(in: [voorbeeld]) == .project(voorbeeld))
    #expect(issue(path: path).route(in: []) == .folder("/tmp/proj/voorbeeld"))
}

@Test func projectWithAnUnstandardisedPathMatches() {
    let slash = project("Voorbeeld", "/tmp/proj/klanten/../voorbeeld/")
    #expect(issue().route(in: [slash]) == .project(slash))
}

@Test func nearestProjectIsAPlainFunctionOfPathAndProjects() {
    #expect(Project.nearest(to: "/tmp/proj/klanten/sub/bestand.py", in: [outer, klanten, voorbeeld]) == klanten)
    #expect(Project.nearest(to: "/tmp/elders", in: [outer, klanten, voorbeeld]) == nil)
    #expect(Project.nearest(to: "", in: [outer]) == nil)
    #expect(Project.nearest(to: "proj/klanten", in: [outer, klanten]) == nil)
}

// MARK: - The folder of a security issue

@Test func findingOutsideEveryProjectLeavesTheProjectPath() {
    let found = issue(source: "security", findingPath: "/tmp/thuis/.voorbeeldrc")
    #expect(found.route(in: [voorbeeld, klanten]) == .project(voorbeeld))
    #expect(found.route(in: [klanten]) == .folder("/tmp/proj/voorbeeld"))
}

@Test func findingInAFileInsideAProjectGivesThatProject() {
    let found = issue(source: "security", findingPath: "/tmp/proj/klanten/app/instellingen.py")
    #expect(found.route(in: [voorbeeld, klanten]) == .project(klanten))
}

@Test func findingInsideTwoNestedProjectsGivesTheInnerOne() {
    let found = issue(source: "security", findingPath: "/tmp/proj/klanten/app/instellingen.py")
    let app = project("App", "/tmp/proj/klanten/app")
    #expect(found.route(in: [klanten, app, voorbeeld]) == .project(app))
}

@Test func findingInsideAProjectNeedsNoProjectPath() {
    let found = issue(path: "", pathExists: false, source: "security", findingPath: "/tmp/proj/klanten/app/instellingen.py")
    #expect(found.route(in: [klanten]) == .project(klanten))
}

@Test func securityIssueWithoutFindingPathUsesTheProjectPath() {
    #expect(issue(source: "security").route(in: [voorbeeld, klanten]) == .project(voorbeeld))
}

@Test func findingPathOfAnotherSourceIsIgnored() {
    let found = issue(findingPath: "/tmp/proj/klanten/app/instellingen.py")
    #expect(found.route(in: [voorbeeld, klanten]) == .project(voorbeeld))
}

// MARK: - No folder

@Test(arguments: ["", "  "])
func issueWithoutProjectPathGivesAReason(path: String) {
    #expect(issue(path: path, pathExists: false).route(in: [voorbeeld]) == .unknown("Janitor kent geen folder van project voorbeeld"))
}

@Test func issueWhoseFolderDoesNotExistGivesAReason() {
    #expect(issue(pathExists: false).route(in: [voorbeeld]) == .unknown("De folder /tmp/proj/voorbeeld bestaat niet"))
}

// MARK: - The prefill

@Test func prefillIsTheCommandWithTheNumberAndANewline() {
    #expect(issue().prefill == "/janitor 00364\n")
    #expect(JanitorIssue.prefill(for: "00012") == "/janitor 00012\n")
}

@Test func clearPromptIsFourTimesControlU() {
    #expect(JanitorIssue.clearPrompt == "\u{15}\u{15}\u{15}\u{15}")
}
