import KdrawKit
import Testing

struct NormalModeTests {
    @Test func theModesAreTheOnesInTheDocs() {
        #expect(Mode.allCases.map(\.rawValue) == Docs.list("MODES.md"))
    }

    @Test func theEditorStartsInNormalModeWithTheCursorInTheMiddle() {
        let editor = Editor()
        #expect(editor.mode == .normal)
        #expect(editor.cursor == Point(200, 200))
    }

    @Test func movingTheCursorByTensAndOnes() {
        #expect(Editor().type("lljK").cursor == Point(220, 209))
        #expect(Editor().type("<left><S-down>").cursor == Point(190, 201))
    }

    @Test func theCursorStaysOnTheDrawingArea() {
        let editor = Editor().type(String(repeating: "h", count: 50))
        #expect(editor.cursor == Point(0, 200))
    }

    @Test func theStatusLineShowsTheMode() {
        #expect(Editor().status == "NORMAL  ·  cursor 200, 200")
    }

    @Test func aKeyWithNoUseSaysSo() {
        #expect(Editor().type("q").status.hasSuffix("q does nothing here"))
    }
}
