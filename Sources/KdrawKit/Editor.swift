import Foundation

public enum Mode: String, CaseIterable, Sendable {
    case normal, command, insert, layers

    public var name: String { rawValue.uppercased() }
}

public enum Tool: String, CaseIterable, Sendable {
    case color, outlineWidth = "outline width", resize, turn, move, delete, points, flip, cornerRadius = "corner radius"
}

public enum Row: Equatable, Hashable, Sendable {
    case layer(Int)
    case shape(Place)
}

public struct InsertSession: Equatable, Sendable {
    public var layer: Int
    public var index: Int?
    public var shape: Shape
    public var tool: Tool = .move
    public var choosingColor: Bool?
    public var point = 0
}

public final class Editor {
    public private(set) var history: History
    public private(set) var cursor: Point
    public private(set) var mode: Mode = .normal
    public private(set) var message: String?
    public private(set) var insert: InsertSession?
    public private(set) var commandText = ""
    public private(set) var showsGrid = true
    public private(set) var showsRulers = true
    public private(set) var showsHelp = false
    public private(set) var showsLayers = false
    public private(set) var currentLayer = 0
    public private(set) var selectedShape: Int?
    var commandReturn = Mode.normal

    public init(history: History = History()) {
        self.history = history
        cursor = Point((history.drawing.width / 2).rounded(), (history.drawing.height / 2).rounded())
    }

    public var drawing: Drawing { history.drawing }

    public var document: Document { Document(drawing: drawing, history: history.saved) }

    public var screenDrawing: Drawing {
        guard let insert else { return drawing }
        var screen = drawing
        if let index = insert.index {
            screen[Place(insert.layer, index)] = insert.shape
        } else {
            screen.layers[insert.layer].shapes.append(insert.shape)
        }
        return screen
    }

    public func handle(_ key: Key) {
        message = nil
        if showsHelp {
            showsHelp = false
            return
        }
        switch mode {
        case .normal: normal(key)
        case .insert: inserting(key)
        case .command: commanding(key)
        case .layers: layering(key)
        }
    }

    public func handle(_ keys: [Key]) {
        for key in keys { handle(key) }
    }

    func normal(_ key: Key) {
        if let step = Editor.step(key) {
            cursor = clamped(cursor + step)
            return
        }
        switch key {
        case .char("r"): startInsert(Shape(.rectangle, center: cursor, width: 100, height: 60))
        case .char("o"): startInsert(Shape(.oval, center: cursor, width: 80, height: 80))
        case .char("-"): startInsert(Shape(.line, center: cursor, width: 100))
        case .char("i"):
            guard let place = drawing.topShape(at: cursor) else {
                message = "nothing under the cursor"
                return
            }
            startInsert(drawing[place], at: place)
        case .char("d"):
            guard let place = drawing.topShape(at: cursor) else {
                message = "nothing under the cursor"
                return
            }
            duplicate(place)
        case .char(":"): startCommand()
        case .tab:
            showsLayers = true
            mode = .layers
        case .char("u"): undo()
        case .control("r"): redo()
        case .escape: break
        default: message = "\(key.notation) does nothing here"
        }
    }

    func startInsert(_ shape: Shape, at place: Place? = nil) {
        let layer = place?.layer ?? currentLayer
        guard !drawing.layers[layer].hidden else {
            message = "\(drawing.layers[layer].name) is hidden"
            return
        }
        insert = InsertSession(layer: layer, index: place?.index, shape: shape)
        currentLayer = layer
        selectedShape = place?.index ?? drawing.layers[layer].shapes.count
        mode = .insert
    }

    func duplicate(_ place: Place) {
        let copy = drawing[place].moved(by: Point(10, 10))
        currentLayer = place.layer
        cursor = clamped(copy.center)
        startInsert(copy)
    }

    func inserting(_ key: Key) {
        guard var session = insert else { return }
        if let fill = session.choosingColor {
            session.choosingColor = nil
            if case .char(let c) = key, let entry = Palette.entry(c) {
                if fill && session.shape.canFill { session.shape.style.fill = entry.color } else { session.shape.style.stroke = entry.color }
            } else if key != .escape {
                message = "\(key.notation) isn't in the palette"
            }
            insert = session
            return
        }
        if let step = Editor.step(key) {
            apply(session.tool, step: step, to: &session)
            insert = session
            return
        }
        switch key {
        case .char("m"): session.tool = .move
        case .char("s"): session.tool = .resize
        case .char("t"): session.tool = .turn
        case .char("r"):
            guard session.shape.kind == .rectangle else {
                message = "r rounds a rectangle's corners"
                break
            }
            session.tool = .cornerRadius
        case .char("p"):
            session.shape = session.shape.asCurve
            session.tool = .points
            session.point = min(session.point, session.shape.corners.count - 1)
            cursor = clamped(session.shape.corners[session.point])
        case .char("n"), .char("N"), .char("v"), .char("a"), .char("X"), .char("M"):
            editPoints(key, in: &session)
        case .char("f"), .char("F"):
            session.shape = key == .char("f") ? session.shape.flippedLeftRight : session.shape.flippedTopBottom
            if session.tool == .points { cursor = clamped(session.shape.corners[session.point]) }
        case .char("c"): session.choosingColor = true
        case .char("C"): session.choosingColor = false
        case .char("["): session.shape.style.strokeWidth = max(0, session.shape.style.strokeWidth - 1)
        case .char("]"): session.shape.style.strokeWidth += 1
        case .char("x"):
            insert = session
            finishInsert(deleting: true)
            return
        case .escape:
            insert = session
            finishInsert()
            return
        default: message = "\(key.notation) does nothing here"
        }
        insert = session
    }

    func editPoints(_ key: Key, in session: inout InsertSession) {
        guard session.tool == .points, let curve = session.shape.curve else {
            message = "\(key.notation) works with the points tool: p"
            return
        }
        let count = curve.points.count
        switch key {
        case .char("n"): session.point = (session.point + 1) % count
        case .char("N"): session.point = (session.point + count - 1) % count
        case .char("v"): session.shape = session.shape.with(curve.togglingCorner(session.point))
        case .char("a"):
            session.shape = session.shape.with(curve.adding(after: session.point))
            session.point += 1
        case .char("X"):
            guard let fewer = curve.removing(session.point) else {
                message = "\(curve.closed ? "a closed" : "an open") curve keeps \(curve.fewestPoints) points"
                return
            }
            session.shape = session.shape.with(fewer)
            session.point = max(session.point - 1, 0)
        default: session.shape = session.shape.with(curve.nextMethod)
        }
        cursor = clamped(session.shape.corners[session.point])
    }

    func apply(_ tool: Tool, step: Point, to session: inout InsertSession) {
        switch tool {
        case .points:
            guard let curve = session.shape.curve else { return }
            session.shape = session.shape.with(curve.moving(session.point, by: step))
            cursor = clamped(session.shape.corners[session.point])
        case .resize:
            session.shape = session.shape.resized(width: step.x, height: step.y)
        case .turn:
            guard step.y == 0 else {
                message = "h l turn; j k do nothing here"
                return
            }
            session.shape = session.shape.turned(by: step.x.magnitude == 10 ? (step.x > 0 ? 15 : -15) : step.x)
        case .cornerRadius:
            guard step.y == 0 else {
                message = "h l round the corners less, more; j k do nothing here"
                return
            }
            session.shape = session.shape.rounded(by: step.x)
        default:
            session.shape = session.shape.moved(by: step)
            cursor = clamped(session.shape.center)
        }
    }

    func finishInsert(deleting: Bool = false) {
        guard let session = insert else { return }
        insert = nil
        mode = .normal
        let change: Change? = switch (session.index, deleting) {
        case (nil, true): nil
        case (nil, false): .add(session.shape, layer: session.layer)
        case (let index?, true): .delete(Place(session.layer, index))
        case (let index?, false): .update(Place(session.layer, index), shape: session.shape)
        }
        if let change { history.record(change) }
        settle()
    }

    func settle() {
        currentLayer = min(currentLayer, drawing.layers.count - 1)
        let count = drawing.layers[currentLayer].shapes.count
        selectedShape = selectedShape.flatMap { count == 0 ? nil : min($0, count - 1) }
        cursor = clamped(cursor)
    }

    public var rows: [Row] {
        let drawing = screenDrawing
        return drawing.layers.indices.reversed().flatMap { layer in
            [Row.layer(layer)] + drawing.layers[layer].shapes.indices.reversed().map { Row.shape(Place(layer, $0)) }
        }
    }

    public var selection: Row { selectedShape.map { .shape(Place(currentLayer, $0)) } ?? .layer(currentLayer) }

    public func title(of row: Row) -> String {
        let drawing = screenDrawing
        switch row {
        case .layer(let index):
            let layer = drawing.layers[index]
            return layer.hidden ? "\(layer.name) (hidden)" : layer.name
        case .shape(let place):
            return Editor.describe(drawing[place])
        }
    }

    func layering(_ key: Key) {
        switch key {
        case .char("j"), .arrow(.down, shifted: false): select(rows.firstIndex(of: selection)! + 1)
        case .char("k"), .arrow(.up, shifted: false): select(rows.firstIndex(of: selection)! - 1)
        case .char("J"), .arrow(.down, shifted: true): shiftSelection(up: false)
        case .char("K"), .arrow(.up, shifted: true): shiftSelection(up: true)
        case .char("a"): addLayer()
        case .char("x"): deleteSelection()
        case .char("z"): history.record(.hideLayer(currentLayer, hidden: !drawing.layers[currentLayer].hidden))
        case .char("R"): startCommand(with: "name ")
        case .char(":"): startCommand()
        case .char("i"):
            guard case .shape(let place) = selection else {
                message = "i changes a shape; pick one with j k"
                return
            }
            cursor = clamped(drawing[place].center)
            startInsert(drawing[place], at: place)
        case .char("d"):
            guard case .shape(let place) = selection else {
                message = "d duplicates a shape; pick one with j k"
                return
            }
            duplicate(place)
        case .char("u"): undo()
        case .control("r"): redo()
        case .escape, .tab: mode = .normal
        default: message = "\(key.notation) does nothing here"
        }
    }

    func select(_ index: Int) {
        let rows = rows
        switch rows[min(max(index, 0), rows.count - 1)] {
        case .layer(let layer):
            currentLayer = layer
            selectedShape = nil
        case .shape(let place):
            currentLayer = place.layer
            selectedShape = place.index
        }
    }

    func shiftSelection(up: Bool) {
        let layers = drawing.layers
        switch selection {
        case .layer(let index):
            let target = up ? index + 1 : index - 1
            guard layers.indices.contains(target) else {
                message = up ? "already at the top" : "already at the bottom"
                return
            }
            history.record(.moveLayer(from: index, to: target))
            currentLayer = target
        case .shape(let place):
            let target: Place
            if up {
                if place.index + 1 < layers[place.layer].shapes.count {
                    target = Place(place.layer, place.index + 1)
                } else if place.layer + 1 < layers.count {
                    target = Place(place.layer + 1, 0)
                } else {
                    message = "already at the top"
                    return
                }
            } else {
                if place.index > 0 {
                    target = Place(place.layer, place.index - 1)
                } else if place.layer > 0 {
                    target = Place(place.layer - 1, layers[place.layer - 1].shapes.count)
                } else {
                    message = "already at the bottom"
                    return
                }
            }
            history.record(.moveShape(from: place, to: target))
            currentLayer = target.layer
            selectedShape = target.index
        }
    }

    func addLayer() {
        let names = Set(drawing.layers.map(\.name))
        let number = ((drawing.layers.count + 1)...).first { !names.contains("Layer \($0)") }!
        history.record(.addLayer(at: currentLayer + 1, name: "Layer \(number)"))
        currentLayer += 1
        selectedShape = nil
    }

    func deleteSelection() {
        switch selection {
        case .layer(let index):
            guard drawing.layers.count > 1 else {
                message = "a drawing always has a layer"
                return
            }
            history.record(.deleteLayer(index))
            currentLayer = max(index - 1, 0)
            selectedShape = nil
        case .shape(let place):
            history.record(.delete(place))
            selectedShape = place.index > 0 ? place.index - 1 : (drawing.layers[place.layer].shapes.isEmpty ? nil : 0)
        }
    }

    static func step(_ key: Key) -> Point? {
        switch key {
        case .char("h"), .arrow(.left, shifted: false): Point(-10, 0)
        case .char("l"), .arrow(.right, shifted: false): Point(10, 0)
        case .char("k"), .arrow(.up, shifted: false): Point(0, -10)
        case .char("j"), .arrow(.down, shifted: false): Point(0, 10)
        case .char("H"), .arrow(.left, shifted: true): Point(-1, 0)
        case .char("L"), .arrow(.right, shifted: true): Point(1, 0)
        case .char("K"), .arrow(.up, shifted: true): Point(0, -1)
        case .char("J"), .arrow(.down, shifted: true): Point(0, 1)
        default: nil
        }
    }

    func clamped(_ point: Point) -> Point {
        Point(min(max(point.x, 0), drawing.width), min(max(point.y, 0), drawing.height))
    }

    public var canUndo: Bool { history.canUndo || insert != nil }
    public var canRedo: Bool { history.canRedo && insert == nil }

    public func undo() {
        finishInsert()
        if mode != .layers { mode = .normal }
        message = history.undo() == nil ? "nothing to undo" : "undid"
        settle()
    }

    public func redo() {
        guard insert == nil else { return }
        message = history.redo() == nil ? "nothing to redo" : "redid"
        settle()
    }

    public var commandLine: String { mode == .command ? ":" + commandText : "" }

    func startCommand(with text: String = "") {
        commandText = text
        commandReturn = mode
        mode = .command
    }

    func commanding(_ key: Key) {
        switch key {
        case .char(let c): commandText.append(c)
        case .backspace:
            if commandText.isEmpty { mode = commandReturn } else { commandText.removeLast() }
        case .escape: mode = .normal
        case .enter:
            mode = commandReturn
            run(commandText)
        default: break
        }
    }

    func run(_ text: String) {
        let words = text.split(separator: " ").map(String.init)
        guard let name = words.first else { return }
        if let point = Editor.coordinate(text) {
            cursor = clamped(point)
            return
        }
        guard let command = Command(rawValue: name) else {
            let looksLikeCoordinate = text.contains(",") || name.first.map { $0.isNumber || $0 == "-" || $0 == "." } == true
            message = looksLikeCoordinate ? ":x,y needs two numbers like :120,80" : "\(name) isn't a command; :help lists them"
            return
        }
        switch command {
        case .help: showsHelp = true
        case .grid: showsGrid.toggle()
        case .rulers: showsRulers.toggle()
        case .layers:
            showsLayers.toggle()
            if !showsLayers && mode == .layers { mode = .normal }
        case .name:
            let name = text.drop { $0 != " " }.trimmingCharacters(in: .whitespaces)
            guard !name.isEmpty else {
                message = ":name needs a name like :name sky"
                return
            }
            history.record(.renameLayer(currentLayer, name: name))
        case .canvas:
            guard words.count == 2, let size = Editor.size(words[1]) else {
                message = ":canvas needs a size like 600x400"
                return
            }
            history.record(.canvas(width: size.0, height: size.1))
            settle()
        }
    }

    static func coordinate(_ text: String) -> Point? {
        let parts = text.split(separator: ",", omittingEmptySubsequences: false)
            .map { Double($0.trimmingCharacters(in: .whitespaces)) }
        guard parts.count == 2, let x = parts[0], let y = parts[1], x.isFinite, y.isFinite else { return nil }
        return Point(x, y).rounded
    }

    static func size(_ text: String) -> (Double, Double)? {
        let parts = text.split(separator: "x", omittingEmptySubsequences: false).map { Double($0) }
        guard (1...2).contains(parts.count), let width = parts[0], let height = parts.last!,
              width > 0, height > 0, width.isFinite, height.isFinite
        else { return nil }
        return (width.roundedToThousandths, height.roundedToThousandths)
    }

    public var status: String {
        var parts = [mode.name]
        if let insert {
            parts[0] += " \(insert.choosingColor.map { $0 ? "fill" : "outline" } ?? insert.tool.rawValue)"
            parts.append(Editor.describe(insert.shape))
            if insert.tool == .points, let curve = insert.shape.curve {
                let point = curve.points[insert.point]
                parts.append("point \(insert.point + 1) of \(curve.points.count) \(point.corner ? "corner" : "smooth")")
                parts.append(curve.method.name)
            }
        }
        if mode == .layers {
            switch selection {
            case .layer: parts.append(title(of: selection))
            case .shape(let place): parts.append("\(title(of: selection)) on \(drawing.layers[place.layer].name)")
            }
        }
        if let message { parts.append(message) }
        return parts.joined(separator: "  ·  ")
    }

    public static func describe(_ shape: Shape) -> String {
        let size = shape.kind == .line ? Editor.number(shape.width) : "\(Editor.number(shape.width))×\(Editor.number(shape.height))"
        let turned = shape.rotation == 0 ? "" : " turned \(Editor.number(shape.rotation))°"
        let rounded = shape.radius == 0 ? "" : " corners \(Editor.number(shape.radius))"
        return "\(shape.kind.rawValue) \(size) at \(Editor.number(shape.center.x)), \(Editor.number(shape.center.y))\(turned)\(rounded)"
    }

    static func number(_ value: Double) -> String {
        var text = String(format: "%.3f", value)
        while text.hasSuffix("0") { text.removeLast() }
        if text.hasSuffix(".") { text.removeLast() }
        return text == "-0" ? "0" : text
    }
}
