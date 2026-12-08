import Foundation

/// Lets through at most one notification per pane place per minute, and none while the phone asked something recently.
@MainActor public final class PushThrottle {
    /// Seconds between two notifications of the same place.
    public static let perPlace: TimeInterval = 60
    /// Seconds after a phone request during which nothing is sent.
    public static let afterPhone: TimeInterval = 10

    private let now: () -> Date
    private var lastSent: [PhonePaneRef: Date] = [:]
    private var lastPhoneRequest: Date?

    public init(now: @escaping () -> Date = Date.init) {
        self.now = now
    }

    /// Records that the phone asked something just now.
    public func phoneAsked() {
        lastPhoneRequest = now()
    }

    /// Whether a notification for this place may go out now; a yes counts as sent.
    public func shouldNotify(_ place: PhonePaneRef) -> Bool {
        let now = now()
        if let lastPhoneRequest, now.timeIntervalSince(lastPhoneRequest) < Self.afterPhone { return false }
        if let last = lastSent[place], now.timeIntervalSince(last) < Self.perPlace { return false }
        lastSent[place] = now
        return true
    }
}
