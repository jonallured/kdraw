public enum Change: Equatable, Hashable, Sendable {
    case add(Shape, layer: Int)
    case update(Place, shape: Shape)
    case delete(Place)
    case moveShape(from: Place, to: Place)
    case addLayer(at: Int, name: String)
    case deleteLayer(Int)
    case moveLayer(from: Int, to: Int)
    case renameLayer(Int, name: String)
    case hideLayer(Int, hidden: Bool)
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
        case .add(let shape, let layer):
            guard layers.indices.contains(layer) else { return nil }
            drawing.layers[layer].shapes.append(shape)
        case .update(let place, let shape):
            guard contains(place) else { return nil }
            drawing[place] = shape
        case .delete(let place):
            guard contains(place) else { return nil }
            drawing.layers[place.layer].shapes.remove(at: place.index)
        case .moveShape(let from, let to):
            guard contains(from) else { return nil }
            let shape = drawing.layers[from.layer].shapes.remove(at: from.index)
            guard drawing.layers.indices.contains(to.layer),
                  (0...drawing.layers[to.layer].shapes.count).contains(to.index)
            else { return nil }
            drawing.layers[to.layer].shapes.insert(shape, at: to.index)
        case .addLayer(let index, let name):
            guard (0...layers.count).contains(index), !name.isEmpty else { return nil }
            drawing.layers.insert(Layer(name), at: index)
        case .deleteLayer(let index):
            guard layers.indices.contains(index), layers.count > 1 else { return nil }
            drawing.layers.remove(at: index)
        case .moveLayer(let from, let to):
            guard layers.indices.contains(from), layers.indices.contains(to) else { return nil }
            drawing.layers.insert(drawing.layers.remove(at: from), at: to)
        case .renameLayer(let index, let name):
            guard layers.indices.contains(index), !name.isEmpty else { return nil }
            drawing.layers[index].name = name
        case .hideLayer(let index, let hidden):
            guard layers.indices.contains(index) else { return nil }
            drawing.layers[index].hidden = hidden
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
