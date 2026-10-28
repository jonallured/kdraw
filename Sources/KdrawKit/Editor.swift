import Foundation

public enum Mode: String, CaseIterable, Sendable {
    case normal, command, insert

    public var name: String { rawValue.uppercased() }
}

public enum Tool: String, CaseIterable, Sendable {
    case color, outlineWidth = "outline width", resize, turn, move, delete
}

public struct InsertSession: Equatable, Sendable {
    public var index: Int?
    public var shape: Shape
    public var tool: Tool = .move
    public var choosingColor: Bool?
}

public final class Editor {
    public private(set) var history: History
    public private(set) var cursor: Point
    public private(set) var mode: Mode = .normal
    public private(set) var message: String?
    public private(set) var insert: InsertSession?
    public private(set) var commandText = ""
    public private(set) var showsGrid = true
    public private(set) var showsHelp = false

    public init(history: History = History()) {
        self.history = history
        cursor = Point((history.drawing.width / 2).rounded(), (history.drawing.height / 2).rounded())
    }

    public var drawing: Drawing { history.drawing }

    public var document: Document { Document(drawing: drawing, history: history.saved) }

    public var screenDrawing: Drawing {
        guard let insert else { return drawing }
        var screen = drawing
        if let index = insert.index { screen.shapes[index] = insert.shape } else { screen.shapes.append(insert.shape) }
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
            guard let index = drawing.topShape(at: cursor) else {
                message = "nothing under the cursor"
                return
            }
            startInsert(drawing.shapes[index], at: index)
        case .char(":"):
            commandText = ""
            mode = .command
        case .char("u"): undo()
        case .control("r"): redo()
        case .escape: break
        default: message = "\(key.notation) does nothing here"
        }
    }

    func startInsert(_ shape: Shape, at index: Int? = nil) {
        insert = InsertSession(index: index, shape: shape)
        mode = .insert
    }

    func inserting(_ key: Key) {
        guard var session = insert else { return }
        if let fill = session.choosingColor {
            session.choosingColor = nil
            if case .char(let c) = key, let entry = Palette.entry(c) {
                if fill && session.shape.kind != .line { session.shape.style.fill = entry.color } else { session.shape.style.stroke = entry.color }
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

    func apply(_ tool: Tool, step: Point, to session: inout InsertSession) {
        switch tool {
        case .resize:
            session.shape = session.shape.resized(width: step.x, height: step.y)
        case .turn:
            guard step.y == 0 else {
                message = "h l turn; j k do nothing here"
                return
            }
            session.shape = session.shape.turned(by: step.x.magnitude == 10 ? (step.x > 0 ? 15 : -15) : step.x)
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
        case (nil, false): .add(session.shape)
        case (let index?, true): .delete(index: index)
        case (let index?, false): .update(index: index, shape: session.shape)
        }
        if let change { history.record(change) }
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
        mode = .normal
        message = history.undo() == nil ? "nothing to undo" : "undid"
        cursor = clamped(cursor)
    }

    public func redo() {
        guard insert == nil else { return }
        message = history.redo() == nil ? "nothing to redo" : "redid"
        cursor = clamped(cursor)
    }

    public var commandLine: String { mode == .command ? ":" + commandText : "" }

    func commanding(_ key: Key) {
        switch key {
        case .char(let c): commandText.append(c)
        case .backspace:
            if commandText.isEmpty { mode = .normal } else { commandText.removeLast() }
        case .escape: mode = .normal
        case .enter:
            mode = .normal
            run(commandText)
        default: break
        }
    }

    func run(_ text: String) {
        let words = text.split(separator: " ").map(String.init)
        guard let name = words.first else { return }
        guard let command = Command(rawValue: name) else {
            message = "\(name) isn't a command; :help lists them"
            return
        }
        switch command {
        case .help: showsHelp = true
        case .grid: showsGrid.toggle()
        case .canvas:
            guard words.count == 2, let size = Editor.size(words[1]) else {
                message = ":canvas needs a size like 600x400"
                return
            }
            history.record(.canvas(width: size.0, height: size.1))
            cursor = clamped(cursor)
        }
    }

    static func size(_ text: String) -> (Double, Double)? {
        let parts = text.split(separator: "x", omittingEmptySubsequences: false).map { Double($0) }
        guard (1...2).contains(parts.count), let width = parts[0], let height = parts.last!,
              width > 0, height > 0, width.isFinite, height.isFinite
        else { return nil }
        return (width.roundedToThousandths, height.roundedToThousandths)
    }

    public var status: String {
        var parts = [mode.name, "cursor \(Editor.number(cursor.x)), \(Editor.number(cursor.y))"]
        if let insert {
            parts[0] += " \(insert.choosingColor.map { $0 ? "fill" : "outline" } ?? insert.tool.rawValue)"
            parts.append(Editor.describe(insert.shape))
        }
        if let message { parts.append(message) }
        return parts.joined(separator: "  ·  ")
    }

    public static func describe(_ shape: Shape) -> String {
        let size = shape.kind == .line ? Editor.number(shape.width) : "\(Editor.number(shape.width))×\(Editor.number(shape.height))"
        let turned = shape.rotation == 0 ? "" : " turned \(Editor.number(shape.rotation))°"
        return "\(shape.kind.rawValue) \(size) at \(Editor.number(shape.center.x)), \(Editor.number(shape.center.y))\(turned)"
    }

    static func number(_ value: Double) -> String {
        var text = String(format: "%.3f", value)
        while text.hasSuffix("0") { text.removeLast() }
        if text.hasSuffix(".") { text.removeLast() }
        return text == "-0" ? "0" : text
    }
}
