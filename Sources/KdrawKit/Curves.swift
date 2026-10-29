import Foundation

public struct Segment: Equatable, Sendable {
    public var from, c1, c2, to: Point
    public var straight: Bool

    static func line(_ from: Point, _ to: Point) -> Segment {
        Segment(from: from, c1: from, c2: to, to: to, straight: true)
    }

    public var middle: Point {
        if straight { return (from + to) / 2 }
        return (from + c1 * 3 + c2 * 3 + to) / 8
    }
}

struct Run: Equatable {
    var indices: [Int]
    var cyclic: Bool
}

extension Curve {
    public var segments: [Segment] {
        let n = points.count
        guard n >= 2 else { return [] }
        var segments: [Segment] = []
        for run in runs {
            let at = run.indices.map { points[$0].at }
            switch (method, run.cyclic) {
            case (.catmullRom, false): segments += CatmullRom.open(at)
            case (.catmullRom, true): segments += CatmullRom.cyclic(at)
            case (.hobby, false): segments += Hobby.open(at)
            case (.hobby, true): segments += Hobby.cyclic(at)
            }
        }
        guard closed, let start = runs.first?.indices.first, start > 0 else { return segments }
        return Array(segments[(n - start)...] + segments[..<(n - start)])
    }

    var runs: [Run] {
        let n = points.count
        let corners = points.indices.filter { points[$0].corner }
        if !closed {
            let breaks = Array(Set(corners + [0, n - 1])).sorted()
            return zip(breaks, breaks.dropFirst()).map { Run(indices: Array($0...$1), cyclic: false) }
        }
        guard let start = corners.first else { return [Run(indices: Array(0..<n), cyclic: true)] }
        var runs: [Run] = []
        var current = [start]
        for step in 1...n {
            let index = (start + step) % n
            current.append(index)
            if points[index].corner {
                runs.append(Run(indices: current, cyclic: false))
                current = [index]
            }
        }
        return runs
    }
}

enum CatmullRom {
    static let alpha = 0.5

    static func open(_ points: [Point]) -> [Segment] {
        if points.count == 2 { return [.line(points[0], points[1])] }
        let first = points[0] * 2 - points[1]
        let last = points[points.count - 1] * 2 - points[points.count - 2]
        let padded = [first] + points + [last]
        return (0..<points.count - 1).map { i in segment(padded[i], padded[i + 1], padded[i + 2], padded[i + 3]) }
    }

    static func cyclic(_ points: [Point]) -> [Segment] {
        let n = points.count
        return (0..<n).map { i in segment(points[(i + n - 1) % n], points[i], points[(i + 1) % n], points[(i + 2) % n]) }
    }

    static func segment(_ p0: Point, _ p1: Point, _ p2: Point, _ p3: Point) -> Segment {
        func spacing(_ a: Point, _ b: Point) -> Double { max(pow((b - a).length, alpha), 1e-6) }
        let d1 = spacing(p0, p1), d2 = spacing(p1, p2), d3 = spacing(p2, p3)
        let b1 = (p2 * (d1 * d1) - p0 * (d2 * d2) + p1 * (2 * d1 * d1 + 3 * d1 * d2 + d2 * d2)) / (3 * d1 * (d1 + d2))
        let b2 = (p1 * (d3 * d3) - p3 * (d2 * d2) + p2 * (2 * d3 * d3 + 3 * d3 * d2 + d2 * d2)) / (3 * d3 * (d3 + d2))
        return Segment(from: p1, c1: b1, c2: b2, to: p2, straight: false)
    }
}

enum Hobby {
    static let curl = 1.0

    static func open(_ z: [Point]) -> [Segment] {
        let n = z.count - 1
        if n == 1 { return [.line(z[0], z[1])] }
        let delta = (0..<n).map { z[$0 + 1] - z[$0] }
        let d = delta.map { max($0.length, 1e-6) }
        var psi = [Double](repeating: 0, count: n + 1)
        for k in 1..<n { psi[k] = turn(from: delta[k - 1], to: delta[k]) }

        var m = Matrix(size: n + 1)
        m[0, 0] = curl + 2
        m[0, 1] = 2 * curl + 1
        m.rhs[0] = -(2 * curl + 1) * psi[1]
        for k in 1..<n { addCurvatureEquation(&m, row: k, prev: k - 1, next: k + 1, d: d, psi: psi) }
        m[n, n - 1] = 2 * curl + 1
        m[n, n] = curl + 2

        let theta = m.solve()
        return (0..<n).map { k in
            controls(z[k], z[k + 1], delta: delta[k], theta: theta[k], phi: -psi[k + 1] - theta[k + 1])
        }
    }

    static func cyclic(_ z: [Point]) -> [Segment] {
        let n = z.count
        let delta = (0..<n).map { z[($0 + 1) % n] - z[$0] }
        let d = delta.map { max($0.length, 1e-6) }
        let psi = (0..<n).map { turn(from: delta[($0 + n - 1) % n], to: delta[$0]) }

        var m = Matrix(size: n)
        for k in 0..<n { addCurvatureEquation(&m, row: k, prev: (k + n - 1) % n, next: (k + 1) % n, d: d, psi: psi) }
        let theta = m.solve()
        return (0..<n).map { k in
            let next = (k + 1) % n
            return controls(z[k], z[next], delta: delta[k], theta: theta[k], phi: -psi[next] - theta[next])
        }
    }

    static func addCurvatureEquation(_ m: inout Matrix, row k: Int, prev: Int, next: Int, d: [Double], psi: [Double]) {
        m[k, prev] += 1 / d[prev]
        m[k, k] += 2 / d[prev] + 2 / d[k]
        m[k, next] += 1 / d[k]
        m.rhs[k] = -2 / d[prev] * psi[k] - 1 / d[k] * psi[next]
    }

    static func turn(from u: Point, to v: Point) -> Double {
        atan2(u.x * v.y - u.y * v.x, u.x * v.x + u.y * v.y)
    }

    static func controls(_ from: Point, _ to: Point, delta: Point, theta: Double, phi: Double) -> Segment {
        Segment(from: from,
                c1: from + delta.rotated(by: theta) * velocity(theta, phi),
                c2: to - delta.rotated(by: -phi) * velocity(phi, theta),
                to: to, straight: false)
    }

    static func velocity(_ theta: Double, _ phi: Double) -> Double {
        let st = sin(theta), ct = cos(theta), sf = sin(phi), cf = cos(phi)
        let num = 2 + 2.0.squareRoot() * (st - sf / 16) * (sf - st / 16) * (ct - cf)
        let denom = 3 + 1.5 * (5.0.squareRoot() - 1) * ct + 1.5 * (3 - 5.0.squareRoot()) * cf
        return num >= 4 * denom ? 4 : num / denom
    }
}

struct Matrix {
    var size: Int
    var cells: [Double]
    var rhs: [Double]

    init(size: Int) {
        self.size = size
        cells = Array(repeating: 0, count: size * size)
        rhs = Array(repeating: 0, count: size)
    }

    subscript(row: Int, column: Int) -> Double {
        get { cells[row * size + column] }
        set { cells[row * size + column] = newValue }
    }

    func solve() -> [Double] {
        var m = self
        let n = size
        for col in 0..<n {
            let pivot = (col..<n).max { abs(m[$0, col]) < abs(m[$1, col]) }!
            if pivot != col {
                for j in 0..<n { m.cells.swapAt(col * n + j, pivot * n + j) }
                m.rhs.swapAt(col, pivot)
            }
            let p = m[col, col]
            guard abs(p) > 1e-12 else { continue }
            for row in (col + 1)..<n where m[row, col] != 0 {
                let f = m[row, col] / p
                for j in col..<n { m[row, j] -= f * m[col, j] }
                m.rhs[row] -= f * m.rhs[col]
            }
        }
        var x = [Double](repeating: 0, count: n)
        for row in stride(from: n - 1, through: 0, by: -1) {
            var sum = m.rhs[row]
            for j in (row + 1)..<n { sum -= m[row, j] * x[j] }
            x[row] = abs(m[row, row]) > 1e-12 ? sum / m[row, row] : 0
        }
        return x
    }
}

extension Point {
    static func * (a: Point, s: Double) -> Point { Point(a.x * s, a.y * s) }
    static func / (a: Point, s: Double) -> Point { Point(a.x / s, a.y / s) }
    var length: Double { (x * x + y * y).squareRoot() }

    func rotated(by angle: Double) -> Point {
        Point(x * cos(angle) - y * sin(angle), x * sin(angle) + y * cos(angle))
    }
}
