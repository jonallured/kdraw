import KdrawKit
import Testing

struct CornerRadiusTests {
    @Test func rPicksTheCornerRadiusToolAndLRoundsTheCorners() {
        let editor = Editor().type("rrlL")
        #expect(editor.insert?.tool == .cornerRadius)
        #expect(editor.insert?.shape.radius == 11)
        #expect(editor.status == "INSERT corner radius  ·  rectangle 100×60 at 200, 200 corners 11")
    }

    @Test func hRoundsLessButNeverBelowSquare() {
        #expect(Editor().type("rrllh").insert?.shape.radius == 10)
        #expect(Editor().type("rrlhh").insert?.shape.radius == 0)
    }

    @Test func theRadiusStopsAtHalfTheShorterSide() {
        #expect(Editor().type("rrllllll").insert?.shape.radius == 30)
    }

    @Test func jAndKDoNothingWithTheCornerRadiusTool() {
        let editor = Editor().type("rrlj")
        #expect(editor.insert?.shape.radius == 10)
        #expect(editor.status.hasSuffix("h l round the corners less, more; j k do nothing here"))
    }

    @Test func onlyARectangleHasCornersToRound() {
        let editor = Editor().type("orl")
        #expect(editor.insert?.tool == .move && editor.insert?.shape.radius == 0)
        #expect(Editor().type("or").status.hasSuffix("r rounds a rectangle's corners"))
    }

    @Test func leavingInsertModeRecordsTheRadius() {
        let editor = Editor().type("rrll<esc>")
        #expect(editor.changesMade == [.add(Shape(.rectangle, center: Point(200, 200), width: 100, height: 60, radius: 20),
                                            layer: 0)])
    }

    @Test func resizingKeepsTheRadiusUntilTheRectangleIsTooSmallForIt() {
        #expect(Editor().type("rrllsl").insert?.shape.radius == 20)
        #expect(Editor().type("rrllskkk").insert?.shape.radius == 15)
    }

    @Test func movingTurningAndFlippingKeepTheRadius() {
        #expect(Editor().type("rrllmltlf").insert?.shape.radius == 20)
    }

    @Test func aRoundedCornerIsntPaintedOrHit() {
        let square = Shape(.rectangle, center: Point(50, 50), width: 40, height: 40, style: Style(fill: .black, stroke: nil))
        var rounded = square
        rounded.radius = 10
        let corner = Point(32, 32)
        #expect(Renderer.image(of: Drawing(width: 100, height: 100, shapes: [square])).pixel(64, 64) == [0, 0, 0, 255])
        #expect(Renderer.image(of: Drawing(width: 100, height: 100, shapes: [rounded])).pixel(64, 64) == [255, 255, 255, 255])
        #expect(square.contains(corner, reach: 0) && !rounded.contains(corner, reach: 0))
        #expect(rounded.contains(Point(50, 30), reach: 0))
    }

    @Test func pTurnsARoundedRectangleIntoTwelvePoints() {
        let curve = Editor().type("rrlp").insert!.shape.curve!
        #expect(curve.points.count == 12)
        #expect(curve.points.prefix(3) == [
            CurvePoint(Point(150, 180), corner: true), CurvePoint(Point(152.929, 172.929)),
            CurvePoint(Point(160, 170), corner: true),
        ])
    }

    @Test func aSquareRoundedAllTheWayBecomesEightSmoothPoints() {
        let curve = Editor().type("rsjjjjrllllllp").insert!.shape.curve!
        #expect(curve.points.count == 8 && curve.points.allSatisfy { !$0.corner })
    }
}
