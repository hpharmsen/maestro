import Foundation

/// Direction to move the focus between panes.
public enum PaneDirection: Sendable {
    case up, down, left, right
}

/// One pane in a column: its share of the column height and, for Claude, the remembered conversation.
public struct PaneSlot: Codable, Hashable, Sendable {
    public var share: Double
    public var conversation: String?

    public init(share: Double, conversation: String? = nil) {
        self.share = share
        self.conversation = conversation
    }
}

/// A slot by column and position from the top.
public struct PaneRef: Codable, Hashable, Sendable {
    public let kind: PaneKind
    public let index: Int

    public init(kind: PaneKind, index: Int) {
        self.kind = kind
        self.index = index
    }
}

/// The panes of a project: shells on the left, Claude on the right, each a column of 1 to 3 slots whose shares sum to 1.
/// Mutating functions return false and change nothing when they refuse.
public struct PaneLayout: Codable, Hashable, Sendable {
    public static let maxSlots = 3

    private var shell = [PaneSlot(share: 1)]
    private var claude = [PaneSlot(share: 1)]

    public init() {}

    /// The slots of a column, top first.
    public func slots(_ kind: PaneKind) -> [PaneSlot] { self[kind] }

    /// Adds an empty slot below the given index and equalizes the column; refused at 3 slots.
    @discardableResult public mutating func add(after index: Int, in kind: PaneKind) -> Bool {
        guard self[kind].indices.contains(index), self[kind].count < Self.maxSlots else { return false }
        self[kind].insert(PaneSlot(share: 0), at: index + 1)
        equalize(kind)
        return true
    }

    /// Removes the slot and equalizes its column; refused for the last slot of a column.
    @discardableResult public mutating func close(_ ref: PaneRef) -> Bool {
        guard self[ref.kind].indices.contains(ref.index), self[ref.kind].count > 1 else { return false }
        self[ref.kind].remove(at: ref.index)
        equalize(ref.kind)
        return true
    }

    /// Gives every slot of the column the same share.
    public mutating func equalize(_ kind: PaneKind) {
        let share = 1 / Double(self[kind].count)
        for index in self[kind].indices { self[kind][index].share = share }
    }

    /// Sets the shares of a column, scaled to sum 1; refused for a wrong count or a share that is not positive.
    @discardableResult public mutating func setShares(_ shares: [Double], in kind: PaneKind) -> Bool {
        guard shares.count == self[kind].count, shares.allSatisfy({ $0 > 0 }) else { return false }
        let total = shares.reduce(0, +)
        for (index, share) in shares.enumerated() { self[kind][index].share = share / total }
        return true
    }

    /// Remembers the conversation of a slot, or forgets it with nil.
    @discardableResult public mutating func setConversation(_ conversation: String?, at ref: PaneRef) -> Bool {
        guard self[ref.kind].indices.contains(ref.index) else { return false }
        self[ref.kind][ref.index].conversation = conversation
        return true
    }

    /// The slot to move to: up and down stay in the column, sideways picks the slot that spans the vertical middle.
    public func neighbour(of ref: PaneRef, _ direction: PaneDirection) -> PaneRef? {
        let column = self[ref.kind]
        guard column.indices.contains(ref.index) else { return nil }
        switch (direction, ref.kind) {
        case (.up, _): return ref.index > 0 ? PaneRef(kind: ref.kind, index: ref.index - 1) : nil
        case (.down, _): return ref.index < column.count - 1 ? PaneRef(kind: ref.kind, index: ref.index + 1) : nil
        case (.left, .shell), (.right, .claude): return nil
        case (.left, .claude), (.right, .shell):
            let other: PaneKind = ref.kind == .shell ? .claude : .shell
            let middle = column[..<ref.index].reduce(0) { $0 + $1.share } + column[ref.index].share / 2
            let ends = self[other].reduce(into: [Double]()) { $0.append(($0.last ?? 0) + $1.share) }
            return PaneRef(kind: other, index: ends.firstIndex { middle < $0 } ?? ends.count - 1)
        }
    }

    private subscript(kind: PaneKind) -> [PaneSlot] {
        get { kind == .shell ? shell : claude }
        set { if kind == .shell { shell = newValue } else { claude = newValue } }
    }
}
