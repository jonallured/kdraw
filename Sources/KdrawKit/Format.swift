import Foundation

public struct FormatError: Error, Equatable, CustomStringConvertible {
    public var file: String
    public var path: String
    public var problem: String

    public init(_ file: String, _ path: String, _ problem: String) {
        self.file = file
        self.path = path
        self.problem = problem
    }

    public var description: String { path.isEmpty ? "\(file): \(problem)" : "\(file): \(path): \(problem)" }
}

public struct Document: Equatable, Sendable {
    public var drawing: Drawing
    public var history: [Change]

    public init(drawing: Drawing, history: [Change]) {
        self.drawing = drawing
        self.history = history
    }
}

public enum Format {
    public static let version = 2
    static let changeNames = ["add", "update", "delete", "moveShape", "addLayer", "deleteLayer", "moveLayer",
                              "renameLayer", "hideLayer", "canvas"]
    public static let drawingFile = "drawing.json"
    public static let changesFile = "changes.json"

    public static func files(for document: Document) -> [String: Data] {
        [
            drawingFile: json([
                "version": version,
                "canvas": [document.drawing.width, document.drawing.height],
                "layers": document.drawing.layers.map(object(for:)),
            ]),
            changesFile: json([
                "version": version,
                "history": document.history.map(object(for:)),
            ]),
        ]
    }

    static func json(_ object: [String: Any]) -> Data {
        let data = try! JSONSerialization.data(withJSONObject: object, options: [.prettyPrinted, .sortedKeys])
        return data + Data("\n".utf8)
    }

    static func object(for shape: Shape) -> [String: Any] {
        if let curve = shape.curve {
            var object: [String: Any] = [
                "type": shape.kind.rawValue,
                "points": curve.points.map { ["at": [$0.at.x, $0.at.y], "corner": $0.corner] },
                "closed": curve.closed,
                "method": curve.method.rawValue,
                "stroke": color(shape.style.stroke),
                "strokeWidth": shape.style.strokeWidth,
            ]
            if curve.closed { object["fill"] = color(shape.style.fill) }
            return object
        }
        var object: [String: Any] = [
            "type": shape.kind.rawValue,
            "center": [shape.center.x, shape.center.y],
            "rotation": shape.rotation,
            "stroke": color(shape.style.stroke),
            "strokeWidth": shape.style.strokeWidth,
        ]
        if shape.kind == .line {
            object["length"] = shape.width
        } else {
            object["size"] = [shape.width, shape.height]
            object["fill"] = color(shape.style.fill)
        }
        if shape.radius > 0 { object["radius"] = shape.radius }
        return object
    }

    static func object(for layer: Layer) -> [String: Any] {
        ["name": layer.name, "hidden": layer.hidden, "shapes": layer.shapes.map(object(for:))]
    }

    static func object(for place: Place) -> [Int] { [place.layer, place.index] }

    static func object(for change: Change) -> [String: Any] {
        switch change {
        case .add(let shape, let layer): ["add": ["layer": layer, "shape": object(for: shape)]]
        case .update(let place, let shape): ["update": ["at": object(for: place), "shape": object(for: shape)]]
        case .delete(let place): ["delete": object(for: place)]
        case .moveShape(let from, let to): ["moveShape": ["from": object(for: from), "to": object(for: to)]]
        case .addLayer(let index, let name): ["addLayer": ["index": index, "name": name]]
        case .deleteLayer(let index): ["deleteLayer": index]
        case .moveLayer(let from, let to): ["moveLayer": ["from": from, "to": to]]
        case .renameLayer(let index, let name): ["renameLayer": ["index": index, "name": name]]
        case .hideLayer(let index, let hidden): ["hideLayer": ["index": index, "hidden": hidden]]
        case .canvas(let width, let height): ["canvas": [width, height]]
        }
    }

    static func color(_ color: Color?) -> String { color?.hex ?? "none" }

    public static func document(from files: [String: Data]) throws(FormatError) -> Document {
        let top = try fields(of: drawingFile, in: files, keys: ["version", "canvas", "layers"])
        let changes = try fields(of: changesFile, in: files, keys: ["version", "history"])
        let canvas = try top.pair("canvas")
        guard canvas.x > 0, canvas.y > 0 else { throw top.error("canvas", "must be more than 0 each way") }
        let layers = try top.list("layers").enumerated().map { index, value throws(FormatError) in
            try layer(from: Fields(value, in: drawingFile, at: "layers[\(index)]"))
        }
        guard !layers.isEmpty else { throw top.error("layers", "must have at least one layer") }
        let history = try changes.list("history").enumerated().map { index, value throws(FormatError) in
            try change(from: Fields(value, in: changesFile, at: "history[\(index)]"))
        }
        let drawing = Drawing(width: canvas.x, height: canvas.y, layers: layers)
        let replayed: Drawing
        do {
            replayed = try History(saved: history).drawing
        } catch {
            throw FormatError(changesFile, "history[\(error.change)]", error.problem)
        }
        guard replayed == drawing else { throw changes.error("history", "doesn't replay to the drawing") }
        return Document(drawing: drawing, history: history)
    }

    static func fields(of file: String, in files: [String: Data], keys: Set<String>) throws(FormatError) -> Fields {
        guard let data = files[file] else { throw FormatError(file, "", "missing") }
        guard let root = try? JSONSerialization.jsonObject(with: data) else { throw FormatError(file, "", "not JSON") }
        let fields = try Fields(root, in: file, at: "")
        guard try fields.number("version") == Double(version) else { throw fields.error("version", "must be \(version)") }
        try fields.allow(keys)
        return fields
    }

    static func layer(from fields: Fields) throws(FormatError) -> Layer {
        try fields.allow(["name", "hidden", "shapes"])
        let shapes = try fields.list("shapes").enumerated().map { index, value throws(FormatError) in
            try shape(from: Fields(value, in: fields.file, at: fields.at("shapes[\(index)]")))
        }
        return Layer(try fields.name("name"), hidden: try fields.bool("hidden"), shapes: shapes)
    }

    static func shape(from fields: Fields) throws(FormatError) -> Shape {
        let type = try fields.string("type")
        guard let kind = ShapeKind(rawValue: type) else {
            throw fields.error("type", "\"\(type)\" isn't a shape: \(ShapeKind.allCases.map(\.rawValue).joined(separator: ", "))")
        }
        if kind == .curve { return try curve(from: fields) }
        let common = ["type", "center", "rotation", "stroke", "strokeWidth"]
        let rounded = kind == .rectangle && fields.values["radius"] != nil
        try fields.allow(Set(common + (kind == .line ? ["length"] : ["size", "fill"]) + (rounded ? ["radius"] : [])))
        let center = try fields.pair("center")
        let size = kind == .line ? Point(try fields.number("length"), 0) : try fields.pair("size")
        guard size.x >= 0, size.y >= 0 else { throw fields.error(kind == .line ? "length" : "size", "can't be negative") }
        let width = try fields.number("strokeWidth")
        guard width >= 0 else { throw fields.error("strokeWidth", "can't be negative") }
        let style = Style(fill: kind == .line ? nil : try fields.color("fill"), stroke: try fields.color("stroke"),
                          strokeWidth: width)
        let radius = rounded ? try fields.number("radius") : 0
        guard radius >= 0 else { throw fields.error("radius", "can't be negative") }
        return Shape(kind, center: center, width: size.x, height: size.y, rotation: try fields.number("rotation"),
                     radius: radius, style: style)
    }

    static func curve(from fields: Fields) throws(FormatError) -> Shape {
        let closed = try fields.bool("closed")
        try fields.allow(Set(["type", "points", "closed", "method", "stroke", "strokeWidth"] + (closed ? ["fill"] : [])))
        let points = try fields.list("points").enumerated().map { index, value throws(FormatError) in
            let point = try Fields(value, in: fields.file, at: fields.at("points[\(index)]"))
            try point.allow(["at", "corner"])
            return CurvePoint(try point.pair("at"), corner: try point.bool("corner"))
        }
        let curve = Curve(points, closed: closed, method: try method(from: fields))
        guard points.count >= curve.fewestPoints else {
            throw fields.error("points", "a\(closed ? " closed" : "n open") curve needs at least \(curve.fewestPoints)")
        }
        let width = try fields.number("strokeWidth")
        guard width >= 0 else { throw fields.error("strokeWidth", "can't be negative") }
        let style = Style(fill: closed ? try fields.color("fill") : nil, stroke: try fields.color("stroke"), strokeWidth: width)
        return Shape(curve, style: style)
    }

    static func method(from fields: Fields) throws(FormatError) -> CurveMethod {
        let name = try fields.string("method")
        guard let method = CurveMethod(rawValue: name) else {
            throw fields.error("method", "\"\(name)\" isn't a method: \(CurveMethod.allCases.map(\.rawValue).joined(separator: ", "))")
        }
        return method
    }

    static func change(from fields: Fields) throws(FormatError) -> Change {
        guard fields.values.count == 1, let name = fields.values.keys.first else {
            throw FormatError(fields.file, fields.path, "expected one of \(changeNames.joined(separator: ", "))")
        }
        switch name {
        case "add":
            let add = try fields.fields(name)
            try add.allow(["layer", "shape"])
            return .add(try shape(from: add.fields("shape")), layer: try add.index("layer"))
        case "update":
            let update = try fields.fields(name)
            try update.allow(["at", "shape"])
            return .update(try update.place("at"), shape: try shape(from: update.fields("shape")))
        case "delete":
            return .delete(try fields.place(name))
        case "moveShape":
            let move = try fields.fields(name)
            try move.allow(["from", "to"])
            return .moveShape(from: try move.place("from"), to: try move.place("to"))
        case "addLayer":
            let add = try fields.fields(name)
            try add.allow(["index", "name"])
            return .addLayer(at: try add.index("index"), name: try add.name("name"))
        case "deleteLayer":
            return .deleteLayer(try fields.index(name))
        case "moveLayer":
            let move = try fields.fields(name)
            try move.allow(["from", "to"])
            return .moveLayer(from: try move.index("from"), to: try move.index("to"))
        case "renameLayer":
            let rename = try fields.fields(name)
            try rename.allow(["index", "name"])
            return .renameLayer(try rename.index("index"), name: try rename.name("name"))
        case "hideLayer":
            let hide = try fields.fields(name)
            try hide.allow(["index", "hidden"])
            return .hideLayer(try hide.index("index"), hidden: try hide.bool("hidden"))
        case "canvas":
            let size = try fields.pair(name)
            return .canvas(width: size.x, height: size.y)
        default:
            throw fields.error(name, "isn't a change: \(changeNames.joined(separator: ", "))")
        }
    }

    struct Fields {
        let values: [String: Any]
        let file: String
        let path: String

        init(_ value: Any, in file: String, at path: String) throws(FormatError) {
            guard let values = value as? [String: Any] else { throw FormatError(file, path, "expected an object") }
            self.values = values
            self.file = file
            self.path = path
        }

        func at(_ key: String) -> String { path.isEmpty ? key : "\(path).\(key)" }

        func error(_ key: String, _ problem: String) -> FormatError { FormatError(file, at(key), problem) }

        func allow(_ keys: Set<String>) throws(FormatError) {
            if let unknown = values.keys.sorted().first(where: { !keys.contains($0) }) {
                throw error(unknown, "unknown key")
            }
            if let missing = keys.sorted().first(where: { values[$0] == nil }) {
                throw error(missing, "missing")
            }
        }

        func value(_ key: String) throws(FormatError) -> Any {
            guard let value = values[key] else { throw error(key, "missing") }
            return value
        }

        func fields(_ key: String) throws(FormatError) -> Fields {
            try Fields(try value(key), in: file, at: at(key))
        }

        func number(_ key: String) throws(FormatError) -> Double {
            guard let number = Format.number(from: try value(key)) else { throw error(key, "expected a number") }
            return number
        }

        func index(_ key: String) throws(FormatError) -> Int {
            let number = try number(key)
            guard number >= 0, number == number.rounded() else { throw error(key, "expected an index") }
            return Int(number)
        }

        func string(_ key: String) throws(FormatError) -> String {
            guard let string = try value(key) as? String else { throw error(key, "expected a string") }
            return string
        }

        func name(_ key: String) throws(FormatError) -> String {
            let name = try string(key)
            guard !name.isEmpty else { throw error(key, "can't be empty") }
            return name
        }

        func bool(_ key: String) throws(FormatError) -> Bool {
            guard let number = try value(key) as? NSNumber, CFGetTypeID(number) == CFBooleanGetTypeID() else {
                throw error(key, "expected true or false")
            }
            return number.boolValue
        }

        func place(_ key: String) throws(FormatError) -> Place {
            guard let list = try value(key) as? [Any], list.count == 2,
                  let layer = Format.number(from: list[0]), let index = Format.number(from: list[1]),
                  layer >= 0, index >= 0, layer == layer.rounded(), index == index.rounded()
            else { throw error(key, "expected a layer and an index") }
            return Place(Int(layer), Int(index))
        }

        func list(_ key: String) throws(FormatError) -> [Any] {
            guard let list = try value(key) as? [Any] else { throw error(key, "expected a list") }
            return list
        }

        func pair(_ key: String) throws(FormatError) -> Point {
            guard let list = try value(key) as? [Any], list.count == 2,
                  let a = Format.number(from: list[0]), let b = Format.number(from: list[1])
            else { throw error(key, "expected two numbers") }
            return Point(a, b)
        }

        func color(_ key: String) throws(FormatError) -> Color? {
            let text = try string(key)
            if text == "none" { return nil }
            guard let color = Color(hex: text) else {
                throw error(key, "\"\(text)\" isn't a color: #rrggbb, #rrggbbaa or none")
            }
            return color
        }
    }

    static func number(from value: Any) -> Double? {
        guard let number = value as? NSNumber, CFGetTypeID(number) != CFBooleanGetTypeID() else { return nil }
        let double = number.doubleValue
        return double.isFinite ? double : nil
    }
}
