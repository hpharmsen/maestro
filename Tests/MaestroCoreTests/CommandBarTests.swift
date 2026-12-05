import Foundation
import Testing
@testable import MaestroCore

private func button(_ title: String, _ command: String) -> CommandButton { CommandButton(title: title, command: command) }

private let shell = PaneRef(kind: .shell, index: 0)

// MARK: - Parse

@Test(arguments: [
    ("commit en publish=/commit en draai daarna publish.sh", "commit en publish", "/commit en draai daarna publish.sh"),
    ("/clear", "/clear", "/clear"),
    ("  bouw  =  /hp:build  ", "bouw", "/hp:build"),
    ("a=b=c", "a", "b=c"),
    ("=/clear", "/clear", "/clear"),
    ("\tbouw\t=\t/hp:build\t", "bouw", "/hp:build"),
])
func parseGivesOneButtonPerLine(line: String, title: String, command: String) {
    #expect(CommandBar.parse(line) == [button(title, command)])
}

@Test(arguments: ["", "titel=", "titel =  ", "   ", "\t", "\n\n", " \n\t\n", "="])
func parseGivesNoButton(text: String) {
    #expect(CommandBar.parse(text).isEmpty)
}

@Test func parseSkipsEmptyLinesAndKeepsTheOrder() {
    let text = "\n/clear\n\n   \nbouw=/hp:build\n\t\n/hp:pickup\n"
    #expect(CommandBar.parse(text) == [button("/clear", "/clear"), button("bouw", "/hp:build"), button("/hp:pickup", "/hp:pickup")])
}

@Test func parseDropsWindowsLineEndings() {
    #expect(CommandBar.parse("/clear\r\nbouw=/hp:build\r\n") == [button("/clear", "/clear"), button("bouw", "/hp:build")])
}

// MARK: - File

@Test func readWithoutFileGivesTheFirstFourButtons() throws {
    let support = try makeTempDir()
    #expect(CommandBar.read(in: support) == CommandBar.defaultText)
    #expect(CommandBar.parse(CommandBar.read(in: support)).map(\.command) == ["/clear", "/hp:build", "/hp:handoff", "/hp:pickup"])
    #expect(CommandBar.parse(CommandBar.read(in: support)).map(\.title) == ["/clear", "/hp:build", "/hp:handoff", "/hp:pickup"])
}

@Test func writeThenReadGivesTheSameTextInAMissingFolder() throws {
    let support = try makeTempDir().appendingPathComponent("sub/support")
    let text = "  bouw  =  /hp:build  \r\n\n/clear\n"
    CommandBar.write(text, in: support)
    #expect(CommandBar.fileURL(in: support).lastPathComponent == "commands.txt")
    #expect(try String(contentsOf: support.appendingPathComponent("commands.txt"), encoding: .utf8) == text)
    #expect(CommandBar.read(in: support) == text)
}

@Test func writtenEmptyTextReadsBackEmpty() throws {
    let support = try makeTempDir()
    CommandBar.write("", in: support)
    #expect(CommandBar.read(in: support) == "")
    #expect(CommandBar.parse(CommandBar.read(in: support)).isEmpty)
}

@Test func unreadableFileGivesTheFirstFourButtons() throws {
    let support = try makeTempDir()
    try Data([0xFF, 0xFE, 0xFF]).write(to: CommandBar.fileURL(in: support))
    #expect(CommandBar.read(in: support) == CommandBar.defaultText)
}

// MARK: - Active pane

@Test(arguments: [
    (PaneRef(kind: .claude, index: 1), 0 as Int?, 3, 1 as Int?),
    (PaneRef(kind: .claude, index: 1), 2, 3, 1),
    (PaneRef(kind: .claude, index: 1), nil, 3, 1),
    (shell, 2, 3, 2),
    (shell, nil, 3, 0),
    (shell, 2, 2, 0),
    (nil as PaneRef?, 1, 2, 1),
    (nil, nil, 1, 0),
    (shell, 0, 0, nil),
    (nil, nil, 0, nil),
    (PaneRef(kind: .claude, index: 0), 0, 0, nil),
])
func activePane(focused: PaneRef?, lastUsed: Int?, count: Int, expected: Int?) {
    #expect(CommandBar.activePane(focused: focused, lastUsed: lastUsed, count: count) == expected)
}
