import Foundation
import KdrawKit
import Testing

func curve(_ points: [(Double, Double)], closed: Bool, corners: Set<Int> = [], method: CurveMethod = .hobby) -> Curve {
    Curve(points.enumerated().map { CurvePoint(Point($1.0, $1.1), corner: corners.contains($0)) }, closed: closed, method: method)
}

func length(_ a: Point, _ b: Point) -> Double { ((b.x - a.x) * (b.x - a.x) + (b.y - a.y) * (b.y - a.y)).squareRoot() }

func angle(_ from: Point, _ to: Point) -> Double { atan2(to.y - from.y, to.x - from.x) }

func curvature(_ s: Segment) -> (start: Double, end: Double) {
    func cross(_ a: Point, _ b: Point) -> Double { a.x * b.y - a.y * b.x }
    let a = s.c1 - s.from, b = s.c2 - s.c1, c = s.to - s.c2
    return (2.0 / 3 * cross(a, b) / pow(length(s.from, s.c1), 3), 2.0 / 3 * cross(b, c) / pow(length(s.c2, s.to), 3))
}

struct HobbyTests {
    static let wobbly = [(0.0, 0.0), (30, 12), (55, 8), (90, 30), (120, 26), (150, 50)]

    @Test func fourPointsOnACircleGiveTheUsualCircleHandles() {
        let segments = curve([(1, 0), (0, 1), (-1, 0), (0, -1)], closed: true).segments
        #expect(segments.count == 4)
        for s in segments {
            #expect(abs(length(s.from, s.c1) - 0.5523) < 0.0005)
            #expect(abs(length(s.c2, s.to) - 0.5523) < 0.0005)
            #expect(abs(s.from.x * (s.c1 - s.from).x + s.from.y * (s.c1 - s.from).y) < 1e-9)
        }
    }

    @Test(arguments: [false, true]) func directionIsContinuousThroughSmoothPoints(closed: Bool) {
        let segments = curve(Self.wobbly, closed: closed).segments
        for (s, next) in zip(segments, segments.dropFirst()) {
            #expect(abs(remainder(angle(s.c2, s.to) - angle(next.from, next.c1), 2 * .pi)) < 1e-9)
        }
    }

    @Test func curvatureNearlyMatchesAcrossGentlePoints() {
        let segments = curve([(0, 0), (40, 6), (70, 8), (120, 4), (150, -4), (200, -10)], closed: false).segments
        for (s, next) in zip(segments, segments.dropFirst()) {
            let before = curvature(s).end, after = curvature(next).start
            #expect(abs(before - after) <= 0.1 * max(abs(before), abs(after)) + 1e-5)
        }
    }

    @Test func aSymmetricArcIsSymmetric() {
        let segments = curve([(0, 0), (50, 30), (100, 0)], closed: false).segments
        #expect(abs(length(segments[0].from, segments[0].c1) - length(segments[1].c2, segments[1].to)) < 1e-9)
        #expect(abs(segments[0].c1.y - segments[1].c2.y) < 1e-9)
    }

    @Test func mirroringThePointsMirrorsTheCurve() {
        let a = curve(Self.wobbly, closed: true).segments
        let b = curve(Self.wobbly.map { ($0.0, -$0.1) }, closed: true).segments
        for (s, t) in zip(a, b) {
            #expect(abs(s.c1.x - t.c1.x) < 1e-9 && abs(s.c1.y + t.c1.y) < 1e-9)
            #expect(abs(s.c2.x - t.c2.x) < 1e-9 && abs(s.c2.y + t.c2.y) < 1e-9)
        }
    }
}

struct CatmullRomTests {
    @Test func directionIsContinuous() {
        let segments = curve(HobbyTests.wobbly, closed: true, method: .catmullRom).segments
        for (s, next) in zip(segments, segments.dropFirst()) {
            #expect(abs(remainder(angle(s.c2, s.to) - angle(next.from, next.c1), 2 * .pi)) < 1e-9)
        }
    }

    @Test func movingAPointOnlyChangesTheCurveNextToIt() {
        let before = curve(HobbyTests.wobbly, closed: false, method: .catmullRom)
        let after = before.moving(1, by: Point(0, 10)).segments
        #expect(Array(after[3...]) == Array(before.segments[3...]))
    }
}

struct CornerTests {
    @Test func everySegmentStartsAtItsPoint() {
        for method in CurveMethod.allCases {
            let closed = curve(HobbyTests.wobbly, closed: true, corners: [2, 4], method: method)
            #expect(closed.segments.map(\.from) == closed.points.map(\.at))
            let open = curve(HobbyTests.wobbly, closed: false, corners: [3], method: method)
            #expect(open.segments.map(\.from) == open.points.dropLast().map(\.at))
        }
    }

    @Test func pointsThatAreAllCornersAreJoinedByStraightLines() {
        for method in CurveMethod.allCases {
            let square = curve([(0, 0), (10, 0), (10, 10), (0, 10)], closed: true, corners: [0, 1, 2, 3], method: method)
            #expect(square.segments.allSatisfy { $0.straight })
        }
    }

    @Test func aCornerBreaksTheDirection() {
        let segments = curve([(0, 0), (50, 40), (100, 0), (150, 40), (200, 0)], closed: false, corners: [2]).segments
        #expect(abs(remainder(angle(segments[1].c2, segments[1].to) - angle(segments[2].from, segments[2].c1), 2 * .pi)) > 0.5)
    }
}
