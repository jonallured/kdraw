import CoreGraphics
import Foundation

extension Point {
    public func turned(by degrees: Double, about center: Point) -> Point {
        let radians = degrees * .pi / 180
        let dx = x - center.x, dy = y - center.y
        return Point(center.x + dx * cos(radians) - dy * sin(radians),
                     center.y + dx * sin(radians) + dy * cos(radians))
    }

    var rounded: Point { Point(x.roundedToThousandths, y.roundedToThousandths) }
}

extension Double {
    var roundedToThousandths: Double {
        let value = (self * 1000).rounded() / 1000
        return value == 0 ? 0 : value
    }
}

extension Shape {
    public var ends: (Point, Point) {
        let half = Point(width / 2, 0)
        return ((center - half).turned(by: rotation, about: center), (center + half).turned(by: rotation, about: center))
    }

    public var corners: [Point] {
        if let curve { return curve.points.map(\.at) }
        if kind == .line { return [ends.0, ends.1] }
        let w = width / 2, h = height / 2
        return [Point(-w, -h), Point(w, -h), Point(w, h), Point(-w, h)].map {
            (center + $0).turned(by: rotation, about: center)
        }
    }

    public func contains(_ point: Point, reach: Double = 3) -> Bool {
        if let curve {
            let path = Renderer.path(for: self)
            let outline = path.copy(strokingWithWidth: 2 * reach + style.strokeWidth, lineCap: .round, lineJoin: .round,
                                    miterLimit: 10)
            return outline.contains(point.cgPoint) || (curve.closed && path.contains(point.cgPoint))
        }
        let local = point.turned(by: -rotation, about: center) - center
        switch kind {
        case .rectangle:
            let r = min(radius, largestRadius)
            let outside = Point(max(abs(local.x) - width / 2 + r, 0), max(abs(local.y) - height / 2 + r, 0))
            return outside.length <= r + reach
        case .oval:
            let a = width / 2 + reach, b = height / 2 + reach
            return (local.x * local.x) / (a * a) + (local.y * local.y) / (b * b) <= 1
        case .line:
            return abs(local.y) <= reach && abs(local.x) <= width / 2 + reach
        case .curve:
            return false
        }
    }

    public func moved(by offset: Point) -> Shape {
        if curve != nil { return reshaped { $0 + offset } }
        var shape = self
        shape.center = (center + offset).rounded
        return shape
    }

    public func resized(width dw: Double, height dh: Double) -> Shape {
        if curve != nil {
            let sx = width > 0 ? max(1, width + dw) / width : 1, sy = height > 0 ? max(1, height + dh) / height : 1
            return reshaped { Point(center.x + ($0.x - center.x) * sx, center.y + ($0.y - center.y) * sy) }
        }
        var shape = self
        shape.width = max(1, width + dw).roundedToThousandths
        if kind != .line { shape.height = max(1, height + dh).roundedToThousandths }
        shape.radius = min(radius, shape.largestRadius)
        return shape
    }

    public var largestRadius: Double { kind == .rectangle ? min(width, height) / 2 : 0 }

    public func rounded(by change: Double) -> Shape {
        var shape = self
        shape.radius = min(max(0, radius + change), largestRadius).roundedToThousandths
        return shape
    }

    public func turned(by degrees: Double) -> Shape {
        if curve != nil { return reshaped { $0.turned(by: degrees, about: center) } }
        var shape = self
        var value = (rotation + degrees).truncatingRemainder(dividingBy: 360)
        if value <= -180 { value += 360 }
        if value > 180 { value -= 360 }
        shape.rotation = value.roundedToThousandths
        return shape
    }

    public var flippedLeftRight: Shape { flipped { Point(2 * center.x - $0.x, $0.y) } }

    public var flippedTopBottom: Shape { flipped { Point($0.x, 2 * center.y - $0.y) } }

    func flipped(_ reflect: (Point) -> Point) -> Shape {
        curve != nil ? reshaped(reflect) : turned(by: -2 * rotation)
    }

    func reshaped(_ transform: (Point) -> Point) -> Shape {
        guard var curve else { return self }
        for index in curve.points.indices { curve.points[index].at = transform(curve.points[index].at).rounded }
        return Shape(curve, style: style)
    }

    public func with(_ curve: Curve) -> Shape { Shape(curve, style: style) }

    public var asCurve: Shape {
        switch kind {
        case .curve:
            return self
        case .line:
            return Shape(Curve([CurvePoint(ends.0.rounded), CurvePoint(ends.1.rounded)], closed: false), style: style)
        case .rectangle:
            guard radius > 0 else {
                return Shape(Curve(corners.map { CurvePoint($0.rounded, corner: true) }, closed: true), style: style)
            }
            return Shape(Curve(roundedCorners, closed: true), style: style)
        case .oval:
            let w = width / 2, h = height / 2
            let points = [Point(w, 0), Point(0, h), Point(-w, 0), Point(0, -h)].map {
                CurvePoint((center + $0).turned(by: rotation, about: center).rounded)
            }
            return Shape(Curve(points, closed: true), style: style)
        }
    }
}

extension Shape {
    var roundedCorners: [CurvePoint] {
        let r = min(radius, largestRadius), w = width / 2, h = height / 2, bend = r * (1 - 0.5.squareRoot())
        let local: [CurvePoint] = [
            CurvePoint(Point(-w, -h + r), corner: true), CurvePoint(Point(-w + bend, -h + bend)),
            CurvePoint(Point(-w + r, -h), corner: true),
            CurvePoint(Point(w - r, -h), corner: true), CurvePoint(Point(w - bend, -h + bend)),
            CurvePoint(Point(w, -h + r), corner: true),
            CurvePoint(Point(w, h - r), corner: true), CurvePoint(Point(w - bend, h - bend)),
            CurvePoint(Point(w - r, h), corner: true),
            CurvePoint(Point(-w + r, h), corner: true), CurvePoint(Point(-w + bend, h - bend)),
            CurvePoint(Point(-w, h - r), corner: true),
        ]
        var points = local.map { CurvePoint((center + $0.at).turned(by: rotation, about: center).rounded, corner: $0.corner) }
        var index = 0
        while index < points.count && points.count > 3 {
            let next = (index + 1) % points.count
            if points[index].at == points[next].at {
                points[index].corner = false
                points.remove(at: next)
                if next < index { index -= 1 }
            } else {
                index += 1
            }
        }
        return points
    }
}

extension Curve {
    public func moving(_ index: Int, by offset: Point) -> Curve {
        var curve = self
        curve.points[index].at = (points[index].at + offset).rounded
        return curve
    }

    public func togglingCorner(_ index: Int) -> Curve {
        var curve = self
        curve.points[index].corner.toggle()
        return curve
    }

    public func adding(after index: Int) -> Curve {
        var curve = self
        let at: Point
        if !closed && index == points.count - 1 {
            at = points[index].at + (points[index].at - points[index - 1].at) / 2
        } else {
            at = segments[index].middle
        }
        curve.points.insert(CurvePoint(at.rounded), at: index + 1)
        return curve
    }

    public func removing(_ index: Int) -> Curve? {
        guard points.count > fewestPoints else { return nil }
        var curve = self
        curve.points.remove(at: index)
        return curve
    }

    public var nextMethod: Curve {
        var curve = self
        let methods = CurveMethod.allCases
        curve.method = methods[(methods.firstIndex(of: method)! + 1) % methods.count]
        return curve
    }
}

extension Drawing {
    public func topShape(at point: Point) -> Place? {
        for layer in layers.indices.reversed() where !layers[layer].hidden {
            if let index = layers[layer].shapes.indices.last(where: { layers[layer].shapes[$0].contains(point) }) {
                return Place(layer, index)
            }
        }
        return nil
    }
}
