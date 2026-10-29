import KdrawKit
import Testing

struct PointsToolTests {
    @Test func pTurnsARectangleIntoItsCorners() {
        let editor = Editor().type("rp")
        let curve = editor.insert?.shape.curve
        #expect(curve?.points.map(\.at) == [Point(150, 170), Point(250, 170), Point(250, 230), Point(150, 230)])
        #expect(curve?.points.allSatisfy(\.corner) == true && curve?.closed == true)
        #expect(editor.insert?.tool == .points && editor.cursor == Point(150, 170))
        #expect(editor.status == "INSERT points  ·  cursor 150, 170  ·  curve 100×60 at 200, 200  ·  point 1 of 4 corner  ·  Hobby")
    }

    @Test func pTurnsAnOvalIntoFourSmoothPointsDrawnAsTheSameCircle() {
        let shape = Editor().type("op").insert!.shape
        #expect(shape.curve?.points == [Point(240, 200), Point(200, 240), Point(160, 200), Point(200, 160)].map { CurvePoint($0) })
        for segment in shape.curve!.segments { #expect(abs(length(segment.from, segment.c1) - 40 * 0.5523) < 0.05) }
    }

    @Test func pTurnsALineIntoAnOpenCurveThroughItsEnds() {
        let curve = Editor().type("-p").insert?.shape.curve
        #expect(curve == Curve([CurvePoint(Point(150, 200)), CurvePoint(Point(250, 200))], closed: false))
    }

    @Test func pKeepsTheStyleAndTheTurn() {
        let shape = Editor().type("rcrtlp").insert!.shape
        #expect(shape.style.fill == Palette.entry("r")?.color)
        let corner = Point(150, 170).turned(by: 15, about: Point(200, 200))
        #expect(length(shape.curve!.points[0].at, corner) < 0.001)
    }

    @Test func hjklMoveTheSelectedPointAndTheCursorFollows() {
        let editor = Editor().type("rpnlJ")
        #expect(editor.insert?.shape.curve?.points[1].at == Point(260, 171))
        #expect(editor.cursor == Point(260, 171))
    }

    @Test func nAndNGoRoundThePoints() {
        #expect(Editor().type("rpN").insert?.point == 3)
        #expect(Editor().type("rpnnnn").insert?.point == 0)
    }

    @Test func vSwitchesBetweenCornerAndSmooth() {
        let editor = Editor().type("rpv")
        #expect(editor.insert?.shape.curve?.points[0].corner == false)
        #expect(editor.status.hasSuffix("point 1 of 4 smooth  ·  Hobby"))
    }

    @Test func aAddsAPointOnTheCurveAndSelectsIt() {
        let editor = Editor().type("opa")
        let points = editor.insert!.shape.curve!.points
        #expect(points.count == 5 && editor.insert?.point == 1)
        #expect(abs(length(points[1].at, Point(200, 200)) - 40) < 0.1)
    }

    @Test func aAtTheEndOfAnOpenCurveCarriesItOn() {
        let editor = Editor().type("-pna")
        #expect(editor.insert?.shape.curve?.points.map(\.at) == [Point(150, 200), Point(250, 200), Point(300, 200)])
    }

    @Test func xRemovesThePointButACurveKeepsEnough() {
        let editor = Editor().type("rpnX")
        #expect(editor.insert?.shape.curve?.points.count == 3 && editor.insert?.point == 0)
        editor.type("X")
        #expect(editor.insert?.shape.curve?.points.count == 3)
        #expect(editor.status.hasSuffix("a closed curve keeps 3 points"))
        #expect(Editor().type("-pX").status.hasSuffix("an open curve keeps 2 points"))
        #expect(Editor().type("-pX").insert?.shape.curve?.points.count == 2)
    }

    @Test func mSwitchesTheMethod() {
        #expect(Editor().type("opM").insert?.shape.curve?.method == .catmullRom)
        #expect(Editor().type("opMM").insert?.shape.curve?.method == .hobby)
    }

    @Test func thePointKeysNeedThePointsTool() {
        #expect(Editor().type("rn").status.hasSuffix("n works with the points tool: p"))
        #expect(Editor().type("rpmn").insert?.point == 0)
    }

    @Test func leavingInsertModeMakesTheCurveOneChangeThatUndoTakesBack() {
        let editor = Editor().type("r<esc>ipvnlaX<esc>")
        #expect(editor.changesMade.count == 2)
        #expect(editor.drawing.visibleShapes[0].kind == .curve)
        editor.type("u")
        #expect(editor.drawing.visibleShapes[0].kind == .rectangle)
    }

    @Test func moveResizeAndTurnWorkOnTheCurvesPoints() {
        let moved = Editor().type("rpml").insert!.shape
        #expect(moved.center == Point(210, 200) && moved.curve?.points[0].at == Point(160, 170))
        let resized = Editor().type("rpsl").insert!.shape
        #expect(resized.width == 110 && resized.height == 60 && resized.center == Point(200, 200))
        let turned = Editor().type("rptllllll").insert!.shape
        #expect(abs(turned.width - 60) < 0.01 && abs(turned.height - 100) < 0.01 && turned.rotation == 0)
    }

    @Test func aCurveCanBeChangedAndDuplicated() {
        let editor = Editor().type("op<esc>")
        #expect(editor.type("i").insert?.index == 0)
        editor.type("<esc>d<esc>")
        #expect(editor.drawing.visibleShapes[1].curve?.points[0].at == Point(250, 210))
    }

    @Test func aClosedCurveIsFilledAndAnOpenOneNeverIs() {
        let filled = Editor().type("rcrp<esc>").drawing
        #expect(Renderer.image(of: filled).pixel(400, 400) == [0xd0, 0x02, 0x1b, 255])
        let open = Shape(curve([(10, 10), (90, 90)], closed: false), style: Style(fill: .black))
        #expect(open.style.fill == nil && !open.canFill)
    }
}
