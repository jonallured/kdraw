import Foundation

public struct Point: Equatable, Hashable, Sendable {
    public var x: Double
    public var y: Double

    public init(_ x: Double, _ y: Double) {
        self.x = x
        self.y = y
    }

    public static func + (a: Point, b: Point) -> Point { Point(a.x + b.x, a.y + b.y) }
    public static func - (a: Point, b: Point) -> Point { Point(a.x - b.x, a.y - b.y) }
}

public struct Color: Equatable, Hashable, Sendable {
    public var red, green, blue, alpha: UInt8

    public init(red: UInt8, green: UInt8, blue: UInt8, alpha: UInt8 = 255) {
        self.red = red
        self.green = green
        self.blue = blue
        self.alpha = alpha
    }

    public init?(hex: String) {
        guard hex.hasPrefix("#") else { return nil }
        let digits = hex.dropFirst()
        guard digits.count == 6 || digits.count == 8, digits.allSatisfy(\.isHexDigit),
              let value = UInt32(digits, radix: 16)
        else { return nil }
        let full = digits.count == 6 ? value << 8 | 0xff : value
        self.init(red: UInt8(full >> 24 & 0xff), green: UInt8(full >> 16 & 0xff),
                  blue: UInt8(full >> 8 & 0xff), alpha: UInt8(full & 0xff))
    }

    public var hex: String {
        let rgb = String(format: "#%02x%02x%02x", red, green, blue)
        return alpha == 255 ? rgb : rgb + String(format: "%02x", alpha)
    }

    public static let black = Color(red: 0, green: 0, blue: 0)
    public static let white = Color(red: 255, green: 255, blue: 255)
}

public struct Style: Equatable, Hashable, Sendable {
    public var fill: Color?
    public var stroke: Color?
    public var strokeWidth: Double

    public init(fill: Color? = nil, stroke: Color? = .black, strokeWidth: Double = 1) {
        self.fill = fill
        self.stroke = stroke
        self.strokeWidth = strokeWidth
    }
}

public enum ShapeKind: String, CaseIterable, Sendable {
    case line, rectangle, oval, curve
}

public enum CurveMethod: String, CaseIterable, Sendable {
    case hobby, catmullRom

    public var name: String {
        switch self {
        case .hobby: "Hobby"
        case .catmullRom: "Catmull-Rom"
        }
    }
}

public struct CurvePoint: Equatable, Hashable, Sendable {
    public var at: Point
    public var corner: Bool

    public init(_ at: Point, corner: Bool = false) {
        self.at = at
        self.corner = corner
    }
}

public struct Curve: Equatable, Hashable, Sendable {
    public var points: [CurvePoint]
    public var closed: Bool
    public var method: CurveMethod

    public init(_ points: [CurvePoint], closed: Bool, method: CurveMethod = .hobby) {
        self.points = points
        self.closed = closed
        self.method = method
    }

    public var fewestPoints: Int { closed ? 3 : 2 }
}

public struct Shape: Equatable, Hashable, Sendable {
    public var kind: ShapeKind
    public var center: Point
    public var width: Double
    public var height: Double
    public var rotation: Double
    public var radius: Double = 0
    public var style: Style
    public private(set) var curve: Curve?

    public init(_ kind: ShapeKind, center: Point, width: Double, height: Double = 0,
                rotation: Double = 0, radius: Double = 0, style: Style = Style()) {
        self.kind = kind
        self.center = center
        self.width = width
        self.height = kind == .line ? 0 : height
        self.rotation = rotation
        self.radius = kind == .rectangle ? radius : 0
        self.style = style
    }

    public init(_ curve: Curve, style: Style = Style()) {
        let xs = curve.points.map(\.at.x), ys = curve.points.map(\.at.y)
        let count = Double(max(curve.points.count, 1))
        kind = .curve
        center = Point(xs.reduce(0, +) / count, ys.reduce(0, +) / count).rounded
        width = ((xs.max() ?? 0) - (xs.min() ?? 0)).roundedToThousandths
        height = ((ys.max() ?? 0) - (ys.min() ?? 0)).roundedToThousandths
        rotation = 0
        self.style = style
        if !curve.closed { self.style.fill = nil }
        self.curve = curve
    }

    public var canFill: Bool { kind != .line && curve?.closed != false }
}

public struct Layer: Equatable, Hashable, Sendable {
    public static let firstName = "Layer 1"

    public var name: String
    public var hidden: Bool
    public var shapes: [Shape]

    public init(_ name: String, hidden: Bool = false, shapes: [Shape] = []) {
        self.name = name
        self.hidden = hidden
        self.shapes = shapes
    }
}

public struct Place: Equatable, Hashable, Sendable {
    public var layer: Int
    public var index: Int

    public init(_ layer: Int, _ index: Int) {
        self.layer = layer
        self.index = index
    }
}

public struct Drawing: Equatable, Hashable, Sendable {
    public var width: Double
    public var height: Double
    public var layers: [Layer]

    public init(width: Double = 0, height: Double = 0, layers: [Layer] = []) {
        self.width = width
        self.height = height
        self.layers = layers
    }

    public init(width: Double = 0, height: Double = 0, shapes: [Shape]) {
        self.init(width: width, height: height, layers: [Layer(Layer.firstName, shapes: shapes)])
    }

    public var visibleShapes: [Shape] { layers.filter { !$0.hidden }.flatMap(\.shapes) }

    public func contains(_ place: Place) -> Bool {
        layers.indices.contains(place.layer) && layers[place.layer].shapes.indices.contains(place.index)
    }

    public subscript(place: Place) -> Shape {
        get { layers[place.layer].shapes[place.index] }
        set { layers[place.layer].shapes[place.index] = newValue }
    }
}
