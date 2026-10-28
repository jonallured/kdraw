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
        #expect(editor.history.changes.dropFirst() == [.canvas(width: 100, height: 50)])
        #expect(editor.cursor == Point(100, 50))
        #expect(Editor().type(":canvas 250<cr>").drawing.width == 250)
        #expect(Editor().type(":canvas big<cr>").status.hasSuffix(":canvas needs a size like 600x400"))
    }

    @Test func gridTogglesAndIsntAChange() {
        let editor = Editor().type(":grid<cr>")
        #expect(!editor.showsGrid && editor.history.changes.dropFirst().isEmpty)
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
