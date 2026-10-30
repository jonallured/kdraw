import KdrawKit
import Testing

struct CommandModeTests {
    @Test func theCommandsAreTheOnesInTheDocs() {
        #expect(Command.allCases.map(\.rawValue) == Docs.list("COMMANDS.md"))
    }

    @Test func colonOpensTheCommandLine() {
        let editor = Editor().type(":can")
        #expect(editor.mode == .command && editor.commandLine == ":can")
        #expect(editor.status.hasPrefix("COMMAND"))
    }

    @Test func escLeavesWithoutRunning() {
        let editor = Editor().type(":grid<esc>")
        #expect(editor.mode == .normal && editor.showsGrid && editor.commandLine == "")
    }

    @Test func backspaceEditsAndLeavesWhenEmpty() {
        #expect(Editor().type(":gx<bs>rid<cr>").showsGrid == false)
        #expect(Editor().type(":<bs>").mode == .normal)
    }

    @Test func canvasSetsTheSizeAsAChange() {
        let editor = Editor().type("9l:canvas 100x50<cr>")
        #expect(editor.drawing.width == 100 && editor.drawing.height == 50)
        #expect(editor.changesMade == [.canvas(width: 100, height: 50)])
        #expect(editor.cursor == Point(100, 50))
        #expect(Editor().type(":canvas 250<cr>").drawing.width == 250)
        #expect(Editor().type(":canvas big<cr>").status.hasSuffix(":canvas needs a size like 600x400"))
    }

    @Test func aCoordinateMovesTheCursorThere() {
        let editor = Editor().type(":120,80<cr>")
        #expect(editor.cursor == Point(120, 80) && editor.mode == .normal && editor.changesMade.isEmpty)
        #expect(Editor().type(":12.5, 7.25<cr>").cursor == Point(12.5, 7.25))
        #expect(Editor().type(":-5,900<cr>").cursor == Point(0, 400))
        #expect(Editor().type("<tab>:30,40<cr>").mode == .layers)
    }

    @Test func aCoordinateNeedsTwoNumbers() {
        for text in ["120", "120,", ",80", "120,80,5", "1,y"] {
            let editor = Editor().type(":\(text)<cr>")
            #expect(editor.cursor == Point(200, 200))
            #expect(editor.status.hasSuffix(":x,y needs two numbers like :120,80"), "\(text)")
        }
    }

    @Test func gridTogglesAndIsntAChange() {
        let editor = Editor().type(":grid<cr>")
        #expect(!editor.showsGrid && editor.changesMade.isEmpty)
    }

    @Test func helpShowsUntilTheNextKey() {
        let editor = Editor().type(":help<cr>")
        #expect(editor.showsHelp)
        editor.type("l")
        #expect(!editor.showsHelp && editor.cursor == Point(200, 200))
    }

    @Test func anUnknownCommandSaysSo() {
        #expect(Editor().type(":zap<cr>").status.hasSuffix("zap isn't a command; :help lists them"))
        #expect(Editor().type(":w<cr>").status.hasSuffix("w isn't a command; :help lists them"))
    }
}
