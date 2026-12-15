import Foundation
import Testing
@testable import MaestroCore

/// A clock the test moves by hand.
@MainActor private final class Clock {
    var now = Date(timeIntervalSince1970: 1_000_000)
    func advance(_ seconds: TimeInterval) { now += seconds }
}

@MainActor private func throttle(_ clock: Clock) -> PushThrottle { PushThrottle(now: { clock.now }) }

private let project = UUID()
private func place(_ index: Int, _ kind: PaneKind = .claude) -> PhonePaneRef { PhonePaneRef(project: project, pane: PaneRef(kind: kind, index: index)) }

/// Covers AE7.
@MainActor @Test func threePanesNotifyAndTheSamePaneWaitsAMinute() {
    let clock = Clock(), throttle = throttle(clock)
    #expect(throttle.shouldNotify(place(0)))
    clock.advance(4)
    #expect(throttle.shouldNotify(place(1)))
    clock.advance(4)
    #expect(throttle.shouldNotify(PhonePaneRef(project: UUID(), pane: PaneRef(kind: .claude, index: 0))))
    clock.advance(22)
    #expect(!throttle.shouldNotify(place(0)))
    clock.advance(31)
    #expect(throttle.shouldNotify(place(0)))
}

@MainActor @Test func aRefusedNotificationDoesNotRestartTheMinute() {
    let clock = Clock(), throttle = throttle(clock)
    #expect(throttle.shouldNotify(place(0)))
    clock.advance(59)
    #expect(!throttle.shouldNotify(place(0)))
    clock.advance(1)
    #expect(throttle.shouldNotify(place(0)))
}

@MainActor @Test func kindAndIndexMakeDifferentPlaces() {
    let throttle = throttle(Clock())
    #expect(throttle.shouldNotify(place(0, .claude)))
    #expect(throttle.shouldNotify(place(0, .shell)))
    #expect(throttle.shouldNotify(place(1, .claude)))
}

@MainActor @Test func thePaneThePhoneShowsGivesNoNotification() {
    let clock = Clock(), throttle = throttle(clock)
    throttle.phoneViews(place(0))
    clock.advance(5)
    #expect(!throttle.shouldNotify(place(0)))
    clock.advance(5)
    #expect(throttle.shouldNotify(place(0)))
}

@MainActor @Test func otherPanesStillNotifyWhileThePhoneShowsOne() {
    let clock = Clock(), throttle = throttle(clock)
    throttle.phoneViews(place(0))
    #expect(throttle.shouldNotify(place(1)))
    #expect(throttle.shouldNotify(place(0, .shell)))
}

@Test func workInAnyAppCountsAsWorkOnTheMac() {
    #expect(PushThrottle.macInUse(idle: 10, locked: false, awakeDisplays: 1))
    #expect(!PushThrottle.macInUse(idle: 300, locked: false, awakeDisplays: 1))
}

@Test func aLockedMacOrClosedLidIsNotInUse() {
    #expect(!PushThrottle.macInUse(idle: 10, locked: true, awakeDisplays: 1))
    #expect(!PushThrottle.macInUse(idle: 10, locked: false, awakeDisplays: 0))
}

@MainActor @Test func nothingIsSentWhileHPWorksOnTheMac() {
    var inUse = true
    let throttle = PushThrottle(now: { Clock().now }, macInUse: { inUse })
    #expect(!throttle.shouldNotify(place(0)))
    inUse = false
    #expect(throttle.shouldNotify(place(0)))
}
