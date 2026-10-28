public enum Change: Equatable, Hashable, Sendable {
    case add(Shape)
    case update(index: Int, shape: Shape)
    case delete(index: Int)
    case canvas(width: Double, height: Double)
}

public struct ReplayError: Error, Equatable, CustomStringConvertible {
    public var change: Int
    public var problem: String

    public init(change: Int, problem: String) {
        self.change = change
        self.problem = problem
    }

    public var description: String { "history[\(change)]: \(problem)" }
}

extension Drawing {
    public func applying(_ change: Change) -> Drawing? {
        var drawing = self
        switch change {
        case .add(let shape):
            drawing.shapes.append(shape)
        case .update(let index, let shape):
            guard drawing.shapes.indices.contains(index) else { return nil }
            drawing.shapes[index] = shape
        case .delete(let index):
            guard drawing.shapes.indices.contains(index) else { return nil }
            drawing.shapes.remove(at: index)
        case .canvas(let width, let height):
            guard width > 0, height > 0 else { return nil }
            drawing.width = width
            drawing.height = height
        }
        return drawing
    }

    public static func replaying(_ changes: [Change]) throws(ReplayError) -> Drawing {
        var drawing = Drawing()
        for (index, change) in changes.enumerated() {
            guard let next = drawing.applying(change) else {
                throw ReplayError(change: index, problem: "can't be applied to the drawing before it")
            }
            drawing = next
        }
        return drawing
    }
}
