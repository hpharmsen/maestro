import Foundation
import Testing
@testable import MaestroCore

/// A fresh repository with visible, hidden and ignored files, given to the body and removed afterwards.
private func withProject(_ body: (URL) async throws -> Void) async throws {
    let proj = FileManager.default.temporaryDirectory.appendingPathComponent("maestro-chat-\(UUID().uuidString)")
    defer { try? FileManager.default.removeItem(at: proj) }
    try FileManager.default.createDirectory(at: proj, withIntermediateDirectories: true)
    _ = try await Subprocess.run("/usr/bin/git", ["init", "--initial-branch=main"], proj, nil, 10)
    let files = ["docs/plans/a-plan.md": "# Plan\n", "README.md": "# Voorbeeld\n", "Sources/App.swift": "let a = 1\n",
                 ".env": "SLEUTEL=abc\n", ".gitignore": "build/\n", "build/out.txt": "uit\n"]
    for (path, text) in files {
        let url = proj.appendingPathComponent(path)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(text.utf8).write(to: url)
    }
    try await body(proj)
}

/// The links in one message of Claude, or of HP when `sender` says so.
private func links(_ text: String, in proj: URL, sender: ChatMessage.Sender = .claude) async -> [ChatLink] {
    await ChatPaths.links(in: [ChatMessage(sender: sender, text: text, time: "")], files: ProjectFiles(root: proj.path))
}

@Test func inlineCodeToAnExistingFileIsALink() async throws {
    try await withProject { proj in
        #expect(await links("Plan staat in `docs/plans/a-plan.md`", in: proj)
                == [ChatLink(text: "docs/plans/a-plan.md", path: "docs/plans/a-plan.md")])
    }
}

@Test func trailingPunctuationLeavesTheText() async throws {
    try await withProject { proj in
        #expect(await links("Zie README.md, daarna verder.", in: proj) == [ChatLink(text: "README.md", path: "README.md")])
    }
}

@Test func absolutePathWithLineNumberBecomesRelative() async throws {
    try await withProject { proj in
        let text = proj.path + "/Sources/App.swift:42"
        #expect(await links("Fout in \(text).", in: proj) == [ChatLink(text: text, path: "Sources/App.swift")])
        let real = ProjectFiles.realPath(proj.path)! + "/Sources/App.swift:4:2"
        #expect(await links("`\(real)`", in: proj) == [ChatLink(text: real, path: "Sources/App.swift")])
    }
}

@Test func missingHiddenIgnoredAndFoldersGiveNothing() async throws {
    try await withProject { proj in
        #expect(await links("Niet in docs/weg.md of `.env` of build/out.txt of `docs/` of docs/plans", in: proj).isEmpty)
    }
}

@Test func messagesOfHPGiveNothing() async throws {
    try await withProject { proj in
        #expect(await links("Lees `README.md`", in: proj, sender: .user).isEmpty)
    }
}

@Test func urlsGiveNothing() async throws {
    try await withProject { proj in
        #expect(await links("Zie https://example.com/a.md en `https://example.com/README.md`", in: proj).isEmpty)
    }
}

@Test func eachTextOnce() async throws {
    try await withProject { proj in
        let chat = [ChatMessage(sender: .claude, text: "README.md en `README.md`", time: ""),
                    ChatMessage(sender: .claude, text: "Nog eens README.md.", time: "")]
        #expect(await ChatPaths.links(in: chat, files: ProjectFiles(root: proj.path))
                == [ChatLink(text: "README.md", path: "README.md")])
    }
}
