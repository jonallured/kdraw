import KdrawKit
import Testing

struct GeometryTests {
    let box = Shape(.rectangle, center: Point(50, 50), width: 20, height: 10)

    @Test func moveMovesTheCenter() {
        #expect(box.moved(by: Point(10, -1)).center == Point(60, 49))
    }

    @Test func resizeGrowsAboutTheCenterAndNeverBelowOne() {
        let shape = box.resized(width: 10, height: -20)
        #expect(shape.center == box.center && shape.width == 30 && shape.height == 1)
    }

    @Test func resizeChangesOnlyALinesLength() {
        let line = Shape(.line, center: Point(0, 0), width: 10).resized(width: 5, height: 99)
        #expect(line.width == 15 && line.height == 0)
    }

    @Test func turnIsClockwiseAndStaysInRange() {
        #expect(box.turned(by: 15).rotation == 15)
        #expect(box.turned(by: 180).turned(by: 15).rotation == -165)
        #expect(box.turned(by: -180).rotation == 180)
    }

    @Test func aTurnedLinesEndsMoveClockwise() {
        let line = Shape(.line, center: Point(0, 0), width: 20, rotation: 90)
        #expect(abs(line.ends.0.y + 10) < 1e-9 && abs(line.ends.1.y - 10) < 1e-9)
    }

    @Test func theTopShapeUnderAPointIsFound() {
        let drawing = Drawing(shapes: [box, Shape(.oval, center: Point(55, 50), width: 10, height: 10)])
        #expect(drawing.topShape(at: Point(55, 50)) == Place(0, 1))
        #expect(drawing.topShape(at: Point(42, 50)) == Place(0, 0))
        #expect(drawing.topShape(at: Point(90, 90)) == nil)
    }

    @Test func hittingFollowsATurn() {
        let tall = box.turned(by: 90)
        #expect(tall.contains(Point(50, 59)))
        #expect(!tall.contains(Point(59, 50)))
    }
}
