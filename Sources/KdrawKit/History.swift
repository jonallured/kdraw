public struct History: Equatable, Sendable {
    public private(set) var changes: [Change]
    public private(set) var position: Int
    public private(set) var drawing: Drawing

    public static func start(width: Double = 400, height: Double = 400) -> [Change] {
        [.canvas(width: width, height: height), .addLayer(at: 0, name: Layer.firstName)]
    }

    public init(width: Double = 400, height: Double = 400) {
        precondition(width > 0 && height > 0)
        changes = History.start(width: width, height: height)
        position = changes.count
        drawing = try! Drawing.replaying(changes)
    }

    public init(saved: [Change]) throws(ReplayError) {
        guard case .canvas = saved.first else { throw ReplayError(change: 0, problem: "must be a canvas change") }
        guard saved.count > 1, case .addLayer(at: 0, _) = saved[1] else {
            throw ReplayError(change: 1, problem: "must add the first layer")
        }
        drawing = try Drawing.replaying(saved)
        changes = saved
        position = saved.count
    }

    public var saved: [Change] { Array(changes[..<position]) }

    public var canUndo: Bool { position > History.start().count }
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
