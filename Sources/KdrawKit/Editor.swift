import Foundation

public enum Mode: String, CaseIterable, Sendable {
    case normal, command, insert

    public var name: String { rawValue.uppercased() }
}

public final class Editor {
    public private(set) var history: History
    public private(set) var cursor: Point
    public private(set) var mode: Mode = .normal
    public private(set) var message: String?

    public init(history: History = History()) {
        self.history = history
        cursor = Point((history.drawing.width / 2).rounded(), (history.drawing.height / 2).rounded())
    }

    public var drawing: Drawing { history.drawing }

    public var document: Document { Document(drawing: drawing, history: history.saved) }

    public func handle(_ key: Key) {
        message = nil
        switch mode {
        case .normal: normal(key)
        case .command, .insert: break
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
        message = "\(key.notation) does nothing here"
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

    public var status: String {
        var parts = [mode.name, "cursor \(Editor.number(cursor.x)), \(Editor.number(cursor.y))"]
        if let message { parts.append(message) }
        return parts.joined(separator: "  ·  ")
    }

    static func number(_ value: Double) -> String {
        var text = String(format: "%.3f", value)
        while text.hasSuffix("0") { text.removeLast() }
        if text.hasSuffix(".") { text.removeLast() }
        return text == "-0" ? "0" : text
    }
}
