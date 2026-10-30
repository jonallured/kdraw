import KdrawKit
import Testing

struct UndoTests {
    @Test func uUndoesAndControlRRedoes() {
        let editor = Editor().type("r<esc>o<esc>u")
        #expect(editor.drawing.visibleShapes.map(\.kind) == [.rectangle])
        #expect(editor.status.hasSuffix("undid"))
        editor.type("<C-r>")
        #expect(editor.drawing.visibleShapes.map(\.kind) == [.rectangle, .oval])
        #expect(editor.type("<C-r>").status.hasSuffix("nothing to redo"))
        #expect(Editor().type("u").status.hasSuffix("nothing to undo"))
    }

    @Test func undoingAnInsertUndoesAllOfIt() {
        let editor = Editor().type("r<esc>illcr]<esc>u")
        #expect(editor.drawing.visibleShapes == [Shape(.rectangle, center: Point(200, 200), width: 100, height: 60)])
    }

    @Test func undoInInsertModeFinishesTheShapeThenUndoesIt() {
        let editor = Editor().type("rll")
        editor.undo()
        #expect(editor.mode == .normal && editor.drawing.visibleShapes.isEmpty && editor.canRedo)
    }

    @Test func aNewChangeAfterUndoMeansNoRedo() {
        let editor = Editor().type("r<esc>uo<esc><C-r>")
        #expect(editor.status.hasSuffix("nothing to redo"))
    }

    @Test func undoingACanvasKeepsTheCursorOnIt() {
        let editor = Editor().type(":canvas 600<cr>" + String(repeating: "l", count: 35) + "u")
        #expect(editor.cursor == Point(400, 200))
    }

    struct SplitMix: RandomNumberGenerator {
        var state: UInt64
        mutating func next() -> UInt64 {
            state &+= 0x9E37_79B9_7F4A_7C15
            var z = state
            z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
            z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
            return z ^ (z >> 31)
        }
    }

    @Test func replayingTheHistoryAlwaysGivesTheDrawing() throws {
        let keys = ["h", "j", "k", "l", "H", "L", "r", "o", "-", "i", "<esc>", "<esc>", "m", "s", "t",
                    "c", "C", "r", "b", "n", "[", "]", "x", "u", "<C-r>", ":canvas 300x500<cr>", ":grid<cr>", ":rulers<cr>",
                    "<tab>", "a", "z", "J", "K", "R", "sky<cr>", ":layers<cr>"]
        var random = SplitMix(state: 2026_10_28)
        for run in 0..<300 {
            let editor = Editor()
            var typed = ""
            for _ in 0..<40 {
                let key = keys.randomElement(using: &random)!
                typed += key
                editor.type(key)
                let document = editor.document
                guard try Drawing.replaying(document.history) == document.drawing else {
                    Issue.record("run \(run): the history doesn't replay after \(typed)")
                    return
                }
            }
        }
    }
}
