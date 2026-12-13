import Foundation
import Testing
@testable import MaestroCore

// MARK: - Helpers

/// Runs git in a folder and returns its output.
@discardableResult private func git(_ arguments: String..., in folder: URL) async throws -> String {
    try await Subprocess.run("/usr/bin/git", arguments, folder, nil, 10)
}

/// Gives a fresh temporary folder to the body and removes it afterwards.
private func withFolder(_ body: (URL) async throws -> Void) async throws {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent("maestro-files-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: folder) }
    try await body(folder)
}

/// Writes bytes to a path below a folder, making the folders in between.
private func write(_ data: Data, _ path: String, in folder: URL) throws {
    let url = folder.appendingPathComponent(path)
    try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try data.write(to: url)
}

private func write(_ text: String, _ path: String, in folder: URL) throws { try write(Data(text.utf8), path, in: folder) }

/// Makes a symlink at `path` below a folder that points to `destination`.
private func link(_ path: String, to destination: String, in folder: URL) throws {
    try FileManager.default.createSymbolicLink(atPath: folder.appendingPathComponent(path).path,
                                               withDestinationPath: destination)
}

/// A git repository with an identity of its own, so the git config of the machine does not matter.
private func makeRepo(_ folder: URL) async throws {
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    try await git("init", "--initial-branch=main", in: folder)
    try await git("config", "user.name", "Test Gebruiker", in: folder)
    try await git("config", "user.email", "test@voorbeeld.nl", in: folder)
    try await git("config", "commit.gpgsign", "false", in: folder)
}

/// `root/proj`: a repository with ignored, hidden and visible files, symlinks, and neighbours outside it.
private func makeProject(in root: URL) async throws -> URL {
    let proj = root.appendingPathComponent("proj")
    try await makeRepo(proj)
    try write("node_modules/\n*.log\n", ".gitignore", in: proj)
    try write("# Voorbeeld\n", "README.md", in: proj)
    try write("# Plan\n", "docs/plan.md", in: proj)
    try write("geheim\n", "docs/.geheim.md", in: proj)
    try write("module.exports = 1\n", "node_modules/pakket/index.js", in: proj)
    try write("log\n", "app.log", in: proj)
    try write("log\n", "café.log", in: proj)
    try write("SLEUTEL=abc\n", ".env", in: proj)
    try write("", ".venv/bin/python", in: proj)
    try write("buiten\n", "ander/bestand.txt", in: root)
    try write("buur\n", "proj2/geheim.txt", in: root)
    try link("link", to: "../ander", in: proj)
    try link("intern", to: "README.md", in: proj)
    try link("docs/env", to: "../.env", in: proj)
    try link("docs/link", to: "../node_modules", in: proj)
    return proj
}

private func names(_ listing: ProjectFiles.Listing?) -> [String]? { listing?.entries.map(\.name) }

/// Answers `rev-parse` with true and fails every other git call with exit code 128.
private let brokenGit: ProcessRunner = { _, arguments, _, _, _ in
    if arguments.contains("rev-parse") { return "true\n" }
    throw SubprocessError.failed(exitCode: 128, output: "")
}

// MARK: - Forbidden paths

@Test func listHidesIgnoredHiddenGitAndOutsideLinks() async throws {
    try await withFolder { root in
        let files = ProjectFiles(root: try await makeProject(in: root).path)
        #expect(names(await files.list("")) == ["docs", "intern", "README.md"])
        #expect(await files.list("")?.error == nil)
    }
}

@Test func fileInsideIgnoredFolderIsNotFound() async throws {
    try await withFolder { root in
        let files = ProjectFiles(root: try await makeProject(in: root).path)
        #expect(await files.read("node_modules/pakket/index.js") == nil)
        #expect(await files.visibleURL("node_modules/pakket/index.js") == nil)
        #expect(await files.list("node_modules") == nil)
    }
}

@Test func hiddenFilesAreNotFound() async throws {
    try await withFolder { root in
        let files = ProjectFiles(root: try await makeProject(in: root).path)
        #expect(await files.read(".env") == nil)
        #expect(await files.read("docs/.geheim.md") == nil)
        #expect(await files.list(".git") == nil)
    }
}

@Test func parentAndAbsolutePathsAreNotFound() async throws {
    try await withFolder { root in
        let proj = try await makeProject(in: root)
        let files = ProjectFiles(root: proj.path)
        #expect(await files.read("../ander/bestand.txt") == nil)
        #expect(await files.read(root.appendingPathComponent("ander/bestand.txt").path) == nil)
        #expect(await files.read(proj.appendingPathComponent("README.md").path) == nil)
    }
}

@Test func symlinkOutsideIsNotFoundAndSymlinkInsideWorks() async throws {
    try await withFolder { root in
        let files = ProjectFiles(root: try await makeProject(in: root).path)
        #expect(await files.read("link/bestand.txt") == nil)
        #expect(await files.list("link") == nil)
        #expect(await files.read("intern")?.text == "# Voorbeeld\n")
    }
}

@Test func symlinksToHiddenOrIgnoredPathsAreNotFound() async throws {
    try await withFolder { root in
        let files = ProjectFiles(root: try await makeProject(in: root).path)
        #expect(await files.read("docs/env") == nil)
        #expect(await files.read("docs/link/pakket/index.js") == nil)
        #expect(await files.list("docs/link") == nil)
        #expect(names(await files.list("docs")) == ["plan.md"])
    }
}

@Test func ignoredFileWithAccentIsNotListed() async throws {
    try await withFolder { root in
        let files = ProjectFiles(root: try await makeProject(in: root).path)
        #expect(names(await files.list(""))?.contains("café.log") == false)
        #expect(await files.read("café.log") == nil)
    }
}

@Test func failingCheckIgnoreClosesEverything() async throws {
    try await withFolder { root in
        let files = ProjectFiles(root: try await makeProject(in: root).path, run: brokenGit)
        let listing = await files.list("")
        #expect(listing?.entries == [])
        #expect(listing?.error != nil)
        #expect(await files.read("README.md") == nil)
        #expect(await files.visibleURL("README.md") == nil)
    }
}

@Test func neighbourFolderWithSamePrefixIsNotReachable() async throws {
    try await withFolder { root in
        let proj = try await makeProject(in: root)
        try link("buur", to: "../proj2", in: proj)
        let files = ProjectFiles(root: proj.path)
        #expect(await files.read("../proj2/geheim.txt") == nil)
        #expect(await files.read("buur/geheim.txt") == nil)
        #expect(await files.list("buur") == nil)
    }
}

@Test func folderWithoutGitHidesOnlyDotEntries() async throws {
    try await withFolder { root in
        try write("a\n", "a.txt", in: root)
        try write("b\n", "b.log", in: root)
        try write("v\n", ".verborgen", in: root)
        try write("m\n", ".map/c.txt", in: root)
        let files = ProjectFiles(root: root.path)
        #expect(names(await files.list("")) == ["a.txt", "b.log"])
        #expect(await files.read(".verborgen") == nil)
        #expect(await files.read(".map/c.txt") == nil)
        #expect(await files.read("b.log")?.text == "b\n")
    }
}

// MARK: - List and kind

@Test func listPutsFoldersFirstThenNamesIgnoringCase() async throws {
    try await withFolder { root in
        try FileManager.default.createDirectory(at: root.appendingPathComponent("b"), withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: root.appendingPathComponent("A"), withIntermediateDirectories: true)
        try write("c\n", "c.txt", in: root)
        try write("# B\n", "B.md", in: root)
        let listing = await ProjectFiles(root: root.path).list("")
        #expect(names(listing) == ["A", "b", "B.md", "c.txt"])
        #expect(listing?.entries.map(\.kind) == [.dir, .dir, .markdown, .text])
        #expect(listing?.entries.last?.size == 2)
    }
}

@Test func kindFollowsExtensionAndContent() async throws {
    try await withFolder { root in
        try write("# x\n", "x.md", in: root)
        try write("let x = 1\n", "x.swift", in: root)
        try write("%PDF-1.4\n", "x.pdf", in: root)
        try write("<svg/>", "x.SVG", in: root)
        try write(Data([0x61, 0x00, 0x62]), "nul.txt", in: root)
        try write(String(repeating: "a", count: 1_500_000), "groot.txt", in: root)
        try write(Data(count: 2_000_000), "groot.bin", in: root)
        try write(String(repeating: "a", count: 8191) + "é", "grens.txt", in: root)
        let files = ProjectFiles(root: root.path)
        let kind = { (name: String) in files.kind(of: root.appendingPathComponent(name)) }
        #expect(kind("x.md") == .markdown)
        #expect(kind("x.swift") == .text)
        #expect(kind("x.pdf") == .pdf)
        #expect(kind("x.SVG") == .image)
        #expect(kind("nul.txt") == .other)
        #expect(kind("groot.txt") == .large)
        #expect(kind("groot.bin") == .other)
        #expect(kind("grens.txt") == .text)
        #expect(kind("") == .dir)
    }
}

// MARK: - Read

@Test func readOfPdfOrImageHasNoVersion() async throws {
    try await withFolder { root in
        try write("%PDF-1.4\n", "x.pdf", in: root)
        try write(Data([0x89, 0x50, 0x4E, 0x47]), "x.png", in: root)
        let files = ProjectFiles(root: root.path)
        let pdf = await files.read("x.pdf"), image = await files.read("x.png")
        #expect(pdf?.kind == .pdf && pdf?.version == nil && pdf?.text == nil)
        #expect(image?.kind == .image && image?.version == nil && image?.text == nil)
    }
}

@Test func readGivesTextAndAVersionThatFollowsEveryByte() async throws {
    try await withFolder { root in
        try write("hallo\n", "a.txt", in: root)
        let files = ProjectFiles(root: root.path)
        let first = try #require(await files.read("a.txt"))
        #expect(first.kind == .text && first.text == "hallo\n" && first.editable)
        #expect(first.version?.count == 64)
        try write("hallo!", "a.txt", in: root)
        #expect(await files.read("a.txt")?.version != first.version)
    }
}

// MARK: - Save

@Test func saveWithTheRightVersionWritesAndGivesTheNewVersion() async throws {
    try await withFolder { root in
        try write("oud\n", "a.md", in: root)
        let files = ProjectFiles(root: root.path)
        let version = try #require(await files.read("a.md")?.version)
        let result = await files.save("a.md", text: "nieuw\n", version: version, force: false)
        #expect(try String(contentsOf: root.appendingPathComponent("a.md"), encoding: .utf8) == "nieuw\n")
        #expect(result == .saved(version: try #require(await files.read("a.md")?.version)))
    }
}

@Test func saveWithAnOldVersionConflictsUnlessForced() async throws {
    try await withFolder { root in
        try write("oud\n", "a.txt", in: root)
        let files = ProjectFiles(root: root.path)
        let version = try #require(await files.read("a.txt")?.version)
        try write("van Claude\n", "a.txt", in: root)
        #expect(await files.save("a.txt", text: "van HP\n", version: version, force: false) == .conflict)
        #expect(try String(contentsOf: root.appendingPathComponent("a.txt"), encoding: .utf8) == "van Claude\n")
        if case .saved = await files.save("a.txt", text: "van HP\n", version: version, force: true) {} else {
            Issue.record("force schreef niet")
        }
        #expect(try String(contentsOf: root.appendingPathComponent("a.txt"), encoding: .utf8) == "van HP\n")
    }
}

@Test func crlfFileReadsAsLfAndSavesAsCrlfWithAOneLineDiff() async throws {
    try await withFolder { root in
        try await makeRepo(root)
        try write("een\r\ntwee\r\ndrie\r\n", "a.txt", in: root)
        try await git("add", "-A", in: root)
        try await git("commit", "-m", "begin", in: root)
        let files = ProjectFiles(root: root.path)
        let read = try #require(await files.read("a.txt"))
        #expect(read.text == "een\ntwee\ndrie\n" && read.editable)
        let text = try #require(read.text).replacingOccurrences(of: "twee", with: "TWEE")
        _ = await files.save("a.txt", text: text, version: try #require(read.version), force: false)
        #expect(try Data(contentsOf: root.appendingPathComponent("a.txt")) == Data("een\r\nTWEE\r\ndrie\r\n".utf8))
        #expect(try await git("diff", "--numstat", in: root) == "1\t1\ta.txt\n")
    }
}

@Test func mixedLineEndingsAreNotEditable() async throws {
    try await withFolder { root in
        try write("een\r\ntwee\ndrie\r\n", "a.txt", in: root)
        let files = ProjectFiles(root: root.path)
        let read = try #require(await files.read("a.txt"))
        #expect(!read.editable)
        #expect(await files.save("a.txt", text: "x\n", version: try #require(read.version), force: true) == .notText)
    }
}

@Test func finalNewlineAndByteOrderMarkSurviveARoundTrip() async throws {
    try await withFolder { root in
        let cases = ["zonder.txt": Data("een\ntwee".utf8), "met.txt": Data("een\ntwee\n".utf8),
                     "bom.md": Data([0xEF, 0xBB, 0xBF]) + Data("# Titel\r\n".utf8)]
        let files = ProjectFiles(root: root.path)
        for (name, data) in cases {
            try write(data, name, in: root)
            let read = try #require(await files.read(name))
            let result = await files.save(name, text: try #require(read.text), version: try #require(read.version),
                                          force: false)
            #expect(result == .saved(version: try #require(read.version)), "\(name)")
            #expect(try Data(contentsOf: root.appendingPathComponent(name)) == data, "\(name)")
        }
    }
}

@Test func saveRefusesPdfFolderAndMissingFile() async throws {
    try await withFolder { root in
        try write("%PDF-1.4\n", "x.pdf", in: root)
        try write("a\n", "docs/a.txt", in: root)
        let files = ProjectFiles(root: root.path)
        #expect(await files.save("x.pdf", text: "x", version: "", force: true) == .notText)
        #expect(await files.save("docs", text: "x", version: "", force: true) == .notText)
        #expect(await files.save("weg.txt", text: "x", version: "", force: true) == .notFound)
        #expect(!FileManager.default.fileExists(atPath: root.appendingPathComponent("weg.txt").path))
    }
}
