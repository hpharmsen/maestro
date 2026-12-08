import Foundation
import Testing
@testable import MaestroCore

private let busy = AttentionState.busy, waiting = AttentionState.waiting

/// A tracker with one registered Claude pane.
@MainActor private func makeTracker() -> (AttentionTracker, PaneID, Project.ID) {
    let tracker = AttentionTracker(), pane = PaneID(), project = UUID()
    tracker.register(pane, kind: .claude, project: project)
    return (tracker, pane, project)
}

@MainActor @Test func registeredPaneStartsIdle() {
    let (tracker, pane, project) = makeTracker()
    #expect(tracker.state(ofPane: pane) == .idle)
    #expect(tracker.state(of: project) == .idle)
}

@MainActor @Test func unknownPaneHasNoStateAndUnknownProjectIsIdle() {
    let tracker = AttentionTracker()
    #expect(tracker.state(ofPane: PaneID()) == nil)
    #expect(tracker.state(of: UUID()) == .idle)
}

@MainActor @Test func busyPutsIdlePaneOnBusy() {
    let (tracker, pane, project) = makeTracker()
    #expect(tracker.apply(HookEvent(pane: pane, state: busy)) == false)
    #expect(tracker.state(ofPane: pane) == .busy)
    #expect(tracker.state(of: project) == .busy)
}

@MainActor @Test func busyThenWaitingReportsOneTransition() {
    let (tracker, pane, project) = makeTracker()
    tracker.apply(HookEvent(pane: pane, state: busy))
    #expect(tracker.apply(HookEvent(pane: pane, state: waiting)) == true)
    #expect(tracker.state(ofPane: pane) == .waiting)
    #expect(tracker.state(of: project) == .waiting)
}

@MainActor @Test func busyPutsWaitingPaneOnBusy() {
    let (tracker, pane, _) = makeTracker()
    tracker.apply(HookEvent(pane: pane, state: busy))
    tracker.apply(HookEvent(pane: pane, state: waiting))
    #expect(tracker.apply(HookEvent(pane: pane, state: busy)) == false)
    #expect(tracker.state(ofPane: pane) == .busy)
}

@MainActor @Test func secondWaitingReportsNoTransition() {
    let (tracker, pane, _) = makeTracker()
    tracker.apply(HookEvent(pane: pane, state: busy))
    tracker.apply(HookEvent(pane: pane, state: waiting))
    #expect(tracker.apply(HookEvent(pane: pane, state: waiting)) == false)
    #expect(tracker.state(ofPane: pane) == .waiting)
}

@MainActor @Test func waitingOnIdlePaneLeavesItIdle() {
    let (tracker, pane, _) = makeTracker()
    #expect(tracker.apply(HookEvent(pane: pane, state: waiting)) == false)
    #expect(tracker.state(ofPane: pane) == .idle)
}

@MainActor @Test func leavingPutsWaitingPaneOnIdleAndLeavesBusyPaneBusy() {
    let (tracker, waitingPane, project) = makeTracker()
    let busyPane = PaneID()
    tracker.register(busyPane, kind: .claude, project: project)
    tracker.apply(HookEvent(pane: waitingPane, state: busy))
    tracker.apply(HookEvent(pane: waitingPane, state: waiting))
    tracker.apply(HookEvent(pane: busyPane, state: busy))
    tracker.leave(project)
    #expect(tracker.state(ofPane: waitingPane) == .idle)
    #expect(tracker.state(ofPane: busyPane) == .busy)
}

@MainActor @Test func leavingDoesNotTouchOtherProjects() {
    let (tracker, pane, _) = makeTracker()
    tracker.apply(HookEvent(pane: pane, state: busy))
    tracker.apply(HookEvent(pane: pane, state: waiting))
    tracker.leave(UUID())
    #expect(tracker.state(ofPane: pane) == .waiting)
}

@MainActor @Test func afterLeavingBusyThenWaitingReportsAgain() {
    let (tracker, pane, project) = makeTracker()
    tracker.apply(HookEvent(pane: pane, state: busy))
    tracker.apply(HookEvent(pane: pane, state: waiting))
    tracker.leave(project)
    tracker.apply(HookEvent(pane: pane, state: busy))
    #expect(tracker.apply(HookEvent(pane: pane, state: waiting)) == true)
    #expect(tracker.state(ofPane: pane) == .waiting)
}

@MainActor @Test func waitingRightAfterLeavingReportsNoTransition() {
    let (tracker, pane, project) = makeTracker()
    tracker.apply(HookEvent(pane: pane, state: busy))
    tracker.apply(HookEvent(pane: pane, state: waiting))
    tracker.leave(project)
    #expect(tracker.apply(HookEvent(pane: pane, state: waiting)) == false)
    #expect(tracker.state(ofPane: pane) == .idle)
}

@MainActor @Test func eventForUnregisteredPaneIsIgnored() {
    let (tracker, pane, project) = makeTracker()
    let earlier = PaneID()
    #expect(tracker.apply(HookEvent(pane: earlier, state: busy)) == false)
    #expect(tracker.state(ofPane: earlier) == nil)
    #expect(tracker.state(ofPane: pane) == .idle)
    #expect(tracker.state(of: project) == .idle)
}

@MainActor @Test func unregisteredPaneDisappearsFromAggregate() {
    let (tracker, pane, project) = makeTracker()
    tracker.apply(HookEvent(pane: pane, state: busy))
    tracker.apply(HookEvent(pane: pane, state: waiting))
    tracker.unregister(pane)
    #expect(tracker.state(ofPane: pane) == nil)
    #expect(tracker.state(of: project) == .idle)
}

@MainActor @Test func lateEventAfterUnregisterIsIgnored() {
    let (tracker, pane, project) = makeTracker()
    tracker.apply(HookEvent(pane: pane, state: busy))
    tracker.unregister(pane)
    #expect(tracker.apply(HookEvent(pane: pane, state: waiting)) == false)
    #expect(tracker.state(of: project) == .idle)
}

@MainActor @Test func projectWithOneWaitingAndOneBusyPaneShowsWaiting() {
    let (tracker, first, project) = makeTracker()
    let second = PaneID()
    tracker.register(second, kind: .claude, project: project)
    tracker.apply(HookEvent(pane: first, state: busy))
    tracker.apply(HookEvent(pane: first, state: waiting))
    tracker.apply(HookEvent(pane: second, state: busy))
    #expect(tracker.state(of: project) == .waiting)
}

@MainActor @Test func projectWithOneBusyAndOneIdlePaneShowsBusy() {
    let (tracker, first, project) = makeTracker()
    tracker.register(PaneID(), kind: .claude, project: project)
    tracker.apply(HookEvent(pane: first, state: busy))
    #expect(tracker.state(of: project) == .busy)
}

@MainActor @Test func projectWithShellPaneAndIdleClaudePaneShowsIdle() {
    let (tracker, _, project) = makeTracker()
    let shell = PaneID()
    tracker.register(shell, kind: .shell, project: project)
    #expect(tracker.state(ofPane: shell) == .idle)
    #expect(tracker.state(of: project) == .idle)
}

@MainActor @Test func aggregateOnlyCountsPanesOfThatProject() {
    let (tracker, pane, _) = makeTracker()
    let other = UUID()
    tracker.register(PaneID(), kind: .claude, project: other)
    tracker.apply(HookEvent(pane: pane, state: busy))
    #expect(tracker.state(of: other) == .idle)
}

// MARK: next waiting project

private let bar = (0..<6).map { _ in UUID() }

@Test func withoutWaitingProjectsJumpReturnsNothing() {
    #expect(AttentionTracker.nextWaiting(in: bar, after: bar[2], waiting: []) == nil)
}

@Test func jumpGoesToNextWaitingAfterCurrent() {
    #expect(AttentionTracker.nextWaiting(in: bar, after: bar[2], waiting: [bar[1], bar[4]]) == bar[4])
}

@Test func jumpWrapsAroundToStart() {
    #expect(AttentionTracker.nextWaiting(in: bar, after: bar[4], waiting: [bar[1], bar[4]]) == bar[1])
}

@Test func withoutCurrentJumpGivesFirstWaitingInBar() {
    #expect(AttentionTracker.nextWaiting(in: bar, after: nil, waiting: [bar[4], bar[1]]) == bar[1])
}

@Test func currentAsOnlyWaitingProjectReturnsNothing() {
    #expect(AttentionTracker.nextWaiting(in: bar, after: bar[2], waiting: [bar[2]]) == nil)
}

@Test func emptyBarOrderReturnsNothing() {
    let id = UUID()
    #expect(AttentionTracker.nextWaiting(in: [], after: nil, waiting: [id]) == nil)
    #expect(AttentionTracker.nextWaiting(in: [], after: id, waiting: [id]) == nil)
}

@Test func currentNotInBarGivesFirstWaitingInBar() {
    #expect(AttentionTracker.nextWaiting(in: bar, after: UUID(), waiting: [bar[3], bar[5]]) == bar[3])
}

@Test func waitingProjectOutsideBarIsNeverReturned() {
    #expect(AttentionTracker.nextWaiting(in: bar, after: bar[0], waiting: [UUID()]) == nil)
}

@MainActor @Test func trackerJumpsToWaitingProjectFromItsOwnStates() {
    let tracker = AttentionTracker(), pane = PaneID()
    tracker.register(pane, kind: .claude, project: bar[4])
    tracker.register(PaneID(), kind: .claude, project: bar[1])
    tracker.apply(HookEvent(pane: pane, state: busy))
    tracker.apply(HookEvent(pane: pane, state: waiting))
    #expect(tracker.nextWaiting(in: bar, after: bar[0]) == bar[4])
}

@MainActor @Test func currentOnlyWaitingProjectStillReportedTransition() {
    let (tracker, pane, project) = makeTracker()
    tracker.apply(HookEvent(pane: pane, state: busy))
    #expect(tracker.apply(HookEvent(pane: pane, state: waiting)) == true)
    #expect(tracker.nextWaiting(in: [UUID(), project, UUID()], after: project) == nil)
}

/// Puts a registered pane on waiting through busy, the only way the tracker accepts.
@MainActor private func wait(_ tracker: AttentionTracker, _ pane: PaneID) {
    tracker.apply(HookEvent(pane: pane, state: busy))
    tracker.apply(HookEvent(pane: pane, state: waiting))
}

@MainActor @Test func firstPaneToWaitIsTheLongestWaiting() {
    let (tracker, first, project) = makeTracker(), second = PaneID()
    tracker.register(second, kind: .claude, project: project)
    wait(tracker, first)
    wait(tracker, second)
    #expect(tracker.longestWaiting(in: project) == first)
    tracker.apply(HookEvent(pane: first, state: busy))
    #expect(tracker.longestWaiting(in: project) == second)
}

@MainActor @Test func repeatedWaitingKeepsTheOriginalMoment() {
    let (tracker, first, project) = makeTracker(), second = PaneID()
    tracker.register(second, kind: .claude, project: project)
    wait(tracker, first)
    wait(tracker, second)
    tracker.apply(HookEvent(pane: first, state: waiting))
    #expect(tracker.longestWaiting(in: project) == first)
}

@MainActor @Test func projectWithoutWaitingPaneHasNoLongestWaiting() {
    let (tracker, pane, project) = makeTracker()
    #expect(tracker.longestWaiting(in: project) == nil)
    tracker.apply(HookEvent(pane: pane, state: busy))
    #expect(tracker.longestWaiting(in: project) == nil)
    #expect(tracker.longestWaiting(in: UUID()) == nil)
}

@MainActor @Test func unregisteredPaneIsNotTheLongestWaiting() {
    let (tracker, first, project) = makeTracker(), second = PaneID()
    tracker.register(second, kind: .claude, project: project)
    wait(tracker, first)
    wait(tracker, second)
    tracker.unregister(first)
    #expect(tracker.longestWaiting(in: project) == second)
    tracker.unregister(second)
    #expect(tracker.longestWaiting(in: project) == nil)
}

@MainActor @Test func waitingPaneOfOtherProjectDoesNotCount() {
    let (tracker, pane, project) = makeTracker(), other = PaneID(), otherProject = UUID()
    tracker.register(other, kind: .claude, project: otherProject)
    wait(tracker, other)
    wait(tracker, pane)
    #expect(tracker.longestWaiting(in: project) == pane)
}

@MainActor @Test func leaveClearsTheLongestWaiting() {
    let (tracker, pane, project) = makeTracker()
    wait(tracker, pane)
    tracker.leave(project)
    #expect(tracker.longestWaiting(in: project) == nil)
}

// MARK: waiting panes across projects

@MainActor @Test func waitingPanesOfTwoProjectsComeInTheOrderTheyStartedWaiting() {
    let tracker = AttentionTracker(), first = PaneID(), second = PaneID()
    tracker.register(second, kind: .claude, project: UUID())
    tracker.register(first, kind: .claude, project: UUID())
    wait(tracker, first)
    wait(tracker, second)
    #expect(tracker.waitingPanes() == [first, second])
}

@MainActor @Test func leaveRemovesThePanesOfThatProjectFromWaitingPanes() {
    let (tracker, pane, project) = makeTracker(), other = PaneID()
    tracker.register(other, kind: .claude, project: UUID())
    wait(tracker, pane)
    wait(tracker, other)
    tracker.leave(project)
    #expect(tracker.waitingPanes() == [other])
}

@MainActor @Test func paneThatTurnsBusyDisappearsFromWaitingPanes() {
    let (tracker, pane, _) = makeTracker()
    wait(tracker, pane)
    tracker.apply(HookEvent(pane: pane, state: busy))
    #expect(tracker.waitingPanes().isEmpty)
}

@MainActor @Test func unregisteredPaneDisappearsFromWaitingPanes() {
    let (tracker, pane, _) = makeTracker()
    wait(tracker, pane)
    tracker.unregister(pane)
    #expect(tracker.waitingPanes().isEmpty)
}

@MainActor @Test func projectOfPaneGivesItsProjectAndNilWhenUnknown() {
    let (tracker, pane, project) = makeTracker()
    #expect(tracker.project(ofPane: pane) == project)
    #expect(tracker.project(ofPane: PaneID()) == nil)
}
