import KdrawKit
import Testing

struct DuplicateTests {
    @Test func dCopiesTheShapeUnderTheCursorIntoInsertMode() {
        let editor = Editor().type("r<esc>d")
        #expect(editor.mode == .insert && editor.insert?.index == nil && editor.insert?.tool == .move)
        #expect(editor.insert?.shape == Shape(.rectangle, center: Point(210, 210), width: 100, height: 60))
        #expect(editor.cursor == Point(210, 210) && editor.status == "INSERT move  ·  rectangle 100×60 at 210, 210")
    }

    @Test func theCopyIsOneAddChangeAndKeepsEverythingButWhereItIs() {
        let editor = Editor().type("ocrCbs]]]tl<esc>dll<esc>")
        let original = editor.drawing.visibleShapes[0]
        #expect(editor.changesMade == [.add(original, layer: 0), .add(original.moved(by: Point(30, 10)), layer: 0)])
    }

    @Test func theCopyGoesOnTopOfTheShapesLayer() {
        let editor = Editor().type("r<esc>o<esc><tab>a<esc>hhhhkkd<esc>")
        #expect(editor.drawing.layers.map { $0.shapes.map(\.kind) } == [[.rectangle, .oval, .rectangle], []])
        #expect(editor.currentLayer == 0)
    }

    @Test func dInLayersModeCopiesTheSelectedShape() {
        let editor = Editor().type("r<esc>o<esc>lllll<tab>jd")
        #expect(editor.mode == .insert && editor.cursor == Point(210, 210))
        #expect(editor.insert?.shape == Shape(.rectangle, center: Point(210, 210), width: 100, height: 60))
        #expect(Editor().type("<tab>d").status.hasSuffix("d duplicates a shape; pick one with j k"))
    }

    @Test func thereIsNothingToCopyOffTheShapesOrOnAHiddenLayer() {
        #expect(Editor().type("d").status.hasSuffix("nothing under the cursor"))
        let editor = Editor().type("r<esc><tab>z<esc>d")
        #expect(editor.status.hasSuffix("nothing under the cursor"))
        #expect(editor.type("<tab>d").status.hasSuffix("Layer 1 is hidden"))
        #expect(editor.changesMade.count == 2)
    }

    @Test func undoTakesTheCopyAway() {
        let editor = Editor().type("r<esc>d<esc>u")
        #expect(editor.drawing.visibleShapes == [Shape(.rectangle, center: Point(200, 200), width: 100, height: 60)])
    }
}
