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
        if kind == .line { return [ends.0, ends.1] }
        let w = width / 2, h = height / 2
        return [Point(-w, -h), Point(w, -h), Point(w, h), Point(-w, h)].map {
            (center + $0).turned(by: rotation, about: center)
        }
    }

    public func contains(_ point: Point, reach: Double = 3) -> Bool {
        let local = point.turned(by: -rotation, about: center) - center
        switch kind {
        case .rectangle:
            return abs(local.x) <= width / 2 + reach && abs(local.y) <= height / 2 + reach
        case .oval:
            let a = width / 2 + reach, b = height / 2 + reach
            return (local.x * local.x) / (a * a) + (local.y * local.y) / (b * b) <= 1
        case .line:
            return abs(local.y) <= reach && abs(local.x) <= width / 2 + reach
        }
    }

    public func moved(by offset: Point) -> Shape {
        var shape = self
        shape.center = (center + offset).rounded
        return shape
    }

    public func resized(width dw: Double, height dh: Double) -> Shape {
        var shape = self
        shape.width = max(1, width + dw).roundedToThousandths
        if kind != .line { shape.height = max(1, height + dh).roundedToThousandths }
        return shape
    }

    public func turned(by degrees: Double) -> Shape {
        var shape = self
        var value = (rotation + degrees).truncatingRemainder(dividingBy: 360)
        if value <= -180 { value += 360 }
        if value > 180 { value -= 360 }
        shape.rotation = value.roundedToThousandths
        return shape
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
