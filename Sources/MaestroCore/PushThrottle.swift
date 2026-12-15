import Foundation

/// Lets through at most one notification per pane place per minute, and none while the phone asked something recently
/// or HP is working in Maestro on the Mac.
@MainActor public final class PushThrottle {
    /// Seconds between two notifications of the same place.
    public static let perPlace: TimeInterval = 60
    /// Seconds after a phone request during which nothing is sent.
    public static let afterPhone: TimeInterval = 10
    /// Seconds without keyboard or mouse after which HP no longer counts as working on the Mac.
    nonisolated public static let macIdle: TimeInterval = 300

    private let now: () -> Date
    private let macInUse: @MainActor () -> Bool
    private var lastSent: [PhonePaneRef: Date] = [:]
    private var lastPhoneRequest: Date?

    /// `macInUse` tells whether HP is working in Maestro on the Mac right now; then nothing is sent.
    public init(now: @escaping () -> Date = Date.init, macInUse: @escaping @MainActor () -> Bool = { false }) {
        (self.now, self.macInUse) = (now, macInUse)
    }

    /// Records that the phone asked something just now.
    public func phoneAsked() {
        lastPhoneRequest = now()
    }

    /// Records that the phone shows this place right now.
    public func phoneViews(_ place: PhonePaneRef) {
        lastPhoneRequest = now()
    }

    /// Whether HP works on the Mac, from the seconds since the last keyboard or mouse event, the lock and the awake displays.
    nonisolated public static func macInUse(idle: TimeInterval, locked: Bool, awakeDisplays: Int) -> Bool {
        idle < macIdle
    }

    /// Whether a notification for this place may go out now; a yes counts as sent.
    public func shouldNotify(_ place: PhonePaneRef) -> Bool {
        let now = now()
        if macInUse() { return false }
        if let lastPhoneRequest, now.timeIntervalSince(lastPhoneRequest) < Self.afterPhone { return false }
        if let last = lastSent[place], now.timeIntervalSince(last) < Self.perPlace { return false }
        lastSent[place] = now
        return true
    }
}
