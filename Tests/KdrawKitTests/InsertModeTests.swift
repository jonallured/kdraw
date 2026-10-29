import KdrawKit
import Testing

struct InsertModeTests {
    @Test func theToolsAreTheOnesInTheDocs() {
        #expect(Tool.allCases.map(\.rawValue) == Docs.list("TOOLS.md"))
    }

    @Test func thePaletteIsTheOneInTheDocs() {
        let docs = Palette.entries.map { "\($0.letter): \($0.name)" + ($0.color.map { " \($0.hex)" } ?? "") }
        #expect(docs == Docs.list("COLORS.md"))
    }

    @Test func addingAShapeStartsInsertModeAtTheCursor() {
        let editor = Editor().type("llr")
        #expect(editor.mode == .insert)
        #expect(editor.insert?.shape == Shape(.rectangle, center: Point(220, 200), width: 100, height: 60))
        #expect(editor.status == "INSERT move  ·  cursor 220, 200  ·  rectangle 100×60 at 220, 200")
    }

    @Test func eachShapeCanBeAdded() {
        #expect(Editor().type("r<esc>o<esc>-<esc>").drawing.shapes.map(\.kind) == [.rectangle, .oval, .line])
    }

    @Test func leavingInsertModeMakesEverythingDoneInItOneChange() {
        let editor = Editor().type("ollscrC<esc>tl]<esc>")
        let shape = Shape(.oval, center: Point(220, 200), width: 80, height: 80, rotation: 15,
                          style: Style(fill: Palette.entry("r")?.color, stroke: .black, strokeWidth: 2))
        #expect(editor.mode == .normal)
        #expect(editor.history.changes.dropFirst() == [.add(shape)])
    }

    @Test func whatIsOnScreenIsntSavedWhileInInsertMode() {
        let editor = Editor().type("r")
        #expect(editor.screenDrawing.shapes.count == 1)
        #expect(editor.document.drawing.shapes.isEmpty)
    }

    @Test func changingAShapeUsesTheSameTools() {
        let editor = Editor().type("r<esc>isjjcb<esc>")
        #expect(editor.history.changes.dropFirst().count == 2)
        #expect(editor.drawing.shapes == [
            Shape(.rectangle, center: Point(200, 200), width: 100, height: 80, style: Style(fill: Palette.entry("b")?.color)),
        ])
    }

    @Test func changingNothingMakesNoChange() {
        #expect(Editor().type("r<esc>i<esc>").history.changes.dropFirst().count == 1)
    }

    @Test func insertWorksOnTheTopShapeUnderTheCursor() {
        let editor = Editor().type("r<esc>o<esc>i")
        #expect(editor.insert?.index == 1)
        #expect(Editor().type("i").status.hasSuffix("nothing under the cursor"))
    }

    @Test func moveCarriesTheCursorWithTheShape() {
        let editor = Editor().type("rlJ")
        #expect(editor.insert?.shape.center == Point(210, 201) && editor.cursor == Point(210, 201))
    }

    @Test func resizeAndTurnByTensAndOnes() {
        let editor = Editor().type("rshLktlL")
        #expect(editor.insert?.shape.width == 91 && editor.insert?.shape.height == 50)
        #expect(editor.insert?.shape.rotation == 16)
    }

    @Test func outlineWidthNeverGoesBelowZero() {
        #expect(Editor().type("r[[[").insert?.shape.style.strokeWidth == 0)
    }

    @Test func aLinesColorIsItsOutline() {
        let line = Editor().type("-cr<esc>").drawing.shapes[0]
        #expect(line.style.stroke == Palette.entry("r")?.color && line.style.fill == nil)
    }

    @Test func deleteRemovesTheShapeAndLeavesInsertMode() {
        let editor = Editor().type("r<esc>ix")
        #expect(editor.mode == .normal && editor.drawing.shapes.isEmpty)
        #expect(editor.history.changes.last == .delete(index: 0))
        #expect(Editor().type("rx").history.changes.dropFirst().isEmpty)
    }

    @Test func escWhileWaitingForAColorLetterCancelsTheColorChoiceAndStaysInInsertMode() {
        let editor = Editor().type("rc<esc>")
        #expect(editor.mode == .insert && editor.insert?.choosingColor == nil)
        #expect(editor.screenDrawing == Editor().type("r").screenDrawing)
    }

    @Test func aLetterOutsideThePaletteSaysSo() {
        #expect(Editor().type("rcz").status.hasSuffix("z isn't in the palette"))
    }
}
