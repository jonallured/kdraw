import KdrawKit
import Testing

struct FlipTests {
    @Test func fAndFTurnARectangleOvalOrLineTheOtherWay() {
        for key in ["r", "o", "-"] {
            let turned = Editor().type("\(key)tll").insert!.shape
            for flip in ["f", "F"] {
                let editor = Editor().type("\(key)tll\(flip)")
                #expect(editor.mode == .insert && editor.insert?.tool == .turn)
                #expect(editor.insert?.shape == turned.turned(by: -60))
            }
        }
    }

    @Test func aShapeTurnedHalfwayRoundStaysTurnedHalfwayRound() {
        let editor = Editor().type("rtllllllllllllf")
        #expect(editor.insert?.shape.rotation == 180)
    }

    @Test func aCurvesPointsAreMirroredAboutTheirAverage() {
        let bent = Editor().type("rpkk").insert!.shape
        #expect(bent.center == Point(200, 195))
        let leftRight = Editor().type("rpkkf")
        #expect(leftRight.insert?.shape.corners == [Point(250, 150), Point(150, 170), Point(150, 230), Point(250, 230)])
        #expect(leftRight.insert?.shape.center == bent.center && leftRight.cursor == Point(250, 150))
        let topBottom = Editor().type("rpkkF").insert!.shape
        #expect(topBottom.corners == [Point(150, 240), Point(250, 220), Point(250, 160), Point(150, 160)])
        #expect(topBottom.center == bent.center)
    }

    @Test func flippingTwiceGivesTheShapeBack() {
        let bent = Editor().type("rpkkl").insert!.shape
        #expect(Editor().type("rpkklff").insert?.shape == bent)
        #expect(Editor().type("rpkklFF").insert?.shape == bent)
    }

    @Test func dThenFMakesAMirroredCopy() {
        let editor = Editor().type("rtl<esc>dflllll<esc>")
        let original = Shape(.rectangle, center: Point(200, 200), width: 100, height: 60, rotation: 15)
        let mirrored = Shape(.rectangle, center: Point(260, 210), width: 100, height: 60, rotation: -15)
        #expect(editor.changesMade == [.add(original, layer: 0), .add(mirrored, layer: 0)])
    }
}
