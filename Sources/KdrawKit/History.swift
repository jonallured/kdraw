public struct History: Equatable, Sendable {
    public private(set) var changes: [Change]
    public private(set) var position: Int
    public private(set) var drawing: Drawing

    public init(width: Double = 400, height: Double = 400) {
        precondition(width > 0 && height > 0)
        changes = [.canvas(width: width, height: height)]
        position = 1
        drawing = Drawing(width: width, height: height)
    }

    public init(saved: [Change]) throws(ReplayError) {
        guard case .canvas = saved.first else { throw ReplayError(change: 0, problem: "must be a canvas change") }
        drawing = try Drawing.replaying(saved)
        changes = saved
        position = saved.count
    }

    public var saved: [Change] { Array(changes[..<position]) }

    public var canUndo: Bool { position > 1 }
    public var canRedo: Bool { position < changes.count }

    @discardableResult
    public mutating func record(_ change: Change) -> Bool {
        guard let next = drawing.applying(change), next != drawing else { return false }
        changes.removeSubrange(position...)
        changes.append(change)
        position += 1
        drawing = next
        return true
    }

    @discardableResult
    public mutating func undo() -> Change? {
        guard canUndo else { return nil }
        position -= 1
        drawing = (try? Drawing.replaying(saved)) ?? Drawing()
        return changes[position]
    }

    @discardableResult
    public mutating func redo() -> Change? {
        guard canRedo else { return nil }
        let change = changes[position]
        drawing = drawing.applying(change) ?? drawing
        position += 1
        return change
    }
}
