import Foundation
import Testing
@testable import MaestroCore

/// Shares of a column, rounded so float noise does not matter.
private func shares(_ layout: PaneLayout, _ kind: PaneKind) -> [Double] {
    layout.slots(kind).map { ($0.share * 1000).rounded() / 1000 }
}

/// Layout with the given shares per column and conversations 'c0', 'c1', ... in the Claude column.
private func layout(shell: [Double], claude: [Double]) -> PaneLayout {
    var layout = PaneLayout()
    for kind in [PaneKind.shell, .claude] {
        let wanted = kind == .shell ? shell : claude
        while layout.slots(kind).count < wanted.count { layout.add(after: layout.slots(kind).count - 1, in: kind) }
        layout.setShares(wanted, in: kind)
    }
    for index in claude.indices { layout.setConversation("c\(index)", at: PaneRef(kind: .claude, index: index)) }
    return layout
}

// MARK: Default

@Test func defaultLayoutHasOneShellAndOneClaudeWithFullShareAndNoConversation() {
    let layout = PaneLayout()
    for kind in [PaneKind.shell, .claude] {
        #expect(layout.slots(kind) == [PaneSlot(share: 1)])
        #expect(layout.slots(kind)[0].conversation == nil)
    }
}

// MARK: Adding

@Test func addToColumnOfOneGivesTwoHalvesWithTheNewOneSecond() {
    var layout = PaneLayout()
    layout.setConversation("c0", at: PaneRef(kind: .claude, index: 0))
    let done = layout.add(after: 0, in: .claude)
    #expect(done)
    #expect(shares(layout, .claude) == [0.5, 0.5])
    #expect(layout.slots(.claude).map(\.conversation) == ["c0", nil])
}

@Test func addToColumnOfTwoGivesThreeThirdsAlsoWhenSharesWereUnequal() {
    var layout = layout(shell: [0.8, 0.2], claude: [1])
    let done = layout.add(after: 0, in: .shell)
    #expect(done)
    #expect(shares(layout, .shell) == [0.333, 0.333, 0.333])
}

@Test func addAfterFirstOfTwoPutsTheNewSlotInTheMiddle() {
    var layout = layout(shell: [1], claude: [0.5, 0.5])
    let done = layout.add(after: 0, in: .claude)
    #expect(done)
    #expect(layout.slots(.claude).map(\.conversation) == ["c0", nil, "c1"])
}

@Test func addToColumnOfThreeIsRefusedAndChangesNothing() {
    let full = layout(shell: [1], claude: [0.5, 0.25, 0.25])
    var layout = full
    let done = layout.add(after: 2, in: .claude)
    #expect(!done)
    #expect(layout == full)
}

@Test(arguments: [-1, 1]) func addAfterOutOfRangeIndexIsRefused(index: Int) {
    var layout = PaneLayout()
    let done = layout.add(after: index, in: .shell)
    #expect(!done)
    #expect(layout == PaneLayout())
}

@Test func addInOneColumnLeavesTheOtherUntouched() {
    var layout = layout(shell: [0.7, 0.3], claude: [1])
    let shells = layout.slots(.shell)
    layout.add(after: 0, in: .claude)
    #expect(layout.slots(.shell) == shells)
}

// MARK: Closing

@Test func closingTheMiddleOfThreeGivesTwoHalvesKeepingTheOthersInOrder() {
    var layout = layout(shell: [1], claude: [0.5, 0.25, 0.25])
    let done = layout.close(PaneRef(kind: .claude, index: 1))
    #expect(done)
    #expect(shares(layout, .claude) == [0.5, 0.5])
    #expect(layout.slots(.claude).map(\.conversation) == ["c0", "c2"])
}

@Test func closingTheOnlySlotIsRefused() {
    var layout = PaneLayout()
    let done = layout.close(PaneRef(kind: .shell, index: 0))
    #expect(!done)
    #expect(layout == PaneLayout())
}

@Test(arguments: [-1, 2]) func closingAnOutOfRangeIndexIsRefused(index: Int) {
    let two = layout(shell: [0.5, 0.5], claude: [1])
    var layout = two
    let done = layout.close(PaneRef(kind: .shell, index: index))
    #expect(!done)
    #expect(layout == two)
}

// MARK: Shares and conversations

@Test func setSharesNormalizesToASumOfOne() {
    var layout = layout(shell: [1], claude: [0.5, 0.5])
    let done = layout.setShares([3, 1], in: .claude)
    #expect(done)
    #expect(shares(layout, .claude) == [0.75, 0.25])
}

@Test(arguments: [[1.0], [1.0, 1.0, 1.0], [1.0, 0.0], [1.0, -1.0]])
func setSharesWithWrongCountOrNonPositiveShareIsRefused(wanted: [Double]) {
    let two = layout(shell: [0.5, 0.5], claude: [1])
    var layout = two
    let done = layout.setShares(wanted, in: .shell)
    #expect(!done)
    #expect(layout == two)
}

@Test func equalizeGivesEverySlotTheSameShare() {
    var layout = layout(shell: [0.9, 0.1], claude: [1])
    layout.equalize(.shell)
    #expect(shares(layout, .shell) == [0.5, 0.5])
}

@Test func setConversationOutOfRangeIsRefused() {
    var layout = PaneLayout()
    let done = layout.setConversation("x", at: PaneRef(kind: .claude, index: 1))
    #expect(!done)
    #expect(layout == PaneLayout())
}

@Test func conversationCanBeCleared() {
    var layout = layout(shell: [1], claude: [1])
    let done = layout.setConversation(nil, at: PaneRef(kind: .claude, index: 0))
    #expect(done)
    #expect(layout.slots(.claude)[0].conversation == nil)
}

// MARK: Neighbours

@Test func upAndDownStopAtTheEdgeOfTheColumn() {
    let layout = layout(shell: [1], claude: [0.5, 0.5])
    #expect(layout.neighbour(of: PaneRef(kind: .claude, index: 0), .up) == nil)
    #expect(layout.neighbour(of: PaneRef(kind: .claude, index: 1), .down) == nil)
    #expect(layout.neighbour(of: PaneRef(kind: .claude, index: 1), .up) == PaneRef(kind: .claude, index: 0))
    #expect(layout.neighbour(of: PaneRef(kind: .claude, index: 0), .down) == PaneRef(kind: .claude, index: 1))
}

@Test func rightOfSingleShellWithThreeClaudesIsTheMiddleClaude() {
    let layout = layout(shell: [1], claude: [1, 1, 1])
    #expect(layout.neighbour(of: PaneRef(kind: .shell, index: 0), .right) == PaneRef(kind: .claude, index: 1))
}

@Test func rightOfTallTopShellWithTwoClaudesIsTheTopClaude() {
    let layout = layout(shell: [0.7, 0.3], claude: [0.5, 0.5])
    #expect(layout.neighbour(of: PaneRef(kind: .shell, index: 0), .right) == PaneRef(kind: .claude, index: 0))
    #expect(layout.neighbour(of: PaneRef(kind: .shell, index: 1), .right) == PaneRef(kind: .claude, index: 1))
}

@Test func leftOfAnyClaudeWithOneShellIsThatShell() {
    let layout = layout(shell: [1], claude: [1, 1, 1])
    for index in 0..<3 {
        #expect(layout.neighbour(of: PaneRef(kind: .claude, index: index), .left) == PaneRef(kind: .shell, index: 0))
    }
}

@Test func rightOfClaudeAndLeftOfShellIsNone() {
    let layout = layout(shell: [0.5, 0.5], claude: [0.5, 0.5])
    #expect(layout.neighbour(of: PaneRef(kind: .claude, index: 0), .right) == nil)
    #expect(layout.neighbour(of: PaneRef(kind: .shell, index: 1), .left) == nil)
}

@Test func neighbourOfOutOfRangeSlotIsNone() {
    #expect(PaneLayout().neighbour(of: PaneRef(kind: .shell, index: 1), .right) == nil)
}

// MARK: Coding

@Test func layoutRoundTripsThroughJSON() throws {
    let layout = layout(shell: [0.7, 0.3], claude: [0.5, 0.25, 0.25])
    #expect(try JSONDecoder().decode(PaneLayout.self, from: JSONEncoder().encode(layout)) == layout)
}
