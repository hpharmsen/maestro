import Foundation

/// Lets through at most one notification per pane place per minute, none for the place the phone shows,
/// and none while HP works on the Mac.
@MainActor public final class PushThrottle {
    /// Seconds between two notifications of the same place.
    public static let perPlace: TimeInterval = 60
    /// Seconds after the phone asked for a place during which that place gets no notification.
    public static let afterPhone: TimeInterval = 10
    /// Seconds without keyboard or mouse after which HP no longer counts as working on the Mac.
    nonisolated public static let macIdle: TimeInterval = 300

    private let now: () -> Date
    private let macInUse: @MainActor () -> Bool
    private var lastSent: [PhonePaneRef: Date] = [:]
    private var lastViewed: [PhonePaneRef: Date] = [:]

    /// `macInUse` tells whether HP is working on the Mac right now; then nothing is sent.
    public init(now: @escaping () -> Date = Date.init, macInUse: @escaping @MainActor () -> Bool = { false }) {
        (self.now, self.macInUse) = (now, macInUse)
    }

    /// Records that the phone shows this place right now.
    public func phoneViews(_ place: PhonePaneRef) {
        lastViewed[place] = now()
    }

    /// Whether HP works on the Mac: keyboard or mouse in the last 5 minutes, in any app, with the screen unlocked and on.
    nonisolated public static func macInUse(idle: TimeInterval, locked: Bool, awakeDisplays: Int) -> Bool {
        idle < macIdle && !locked && awakeDisplays > 0
    }

    /// Whether a notification for this place may go out now; a yes counts as sent.
    public func shouldNotify(_ place: PhonePaneRef) -> Bool {
        let now = now()
        if macInUse() { return false }
        if let viewed = lastViewed[place], now.timeIntervalSince(viewed) < Self.afterPhone { return false }
        if let last = lastSent[place], now.timeIntervalSince(last) < Self.perPlace { return false }
        lastSent[place] = now
        return true
    }
}
