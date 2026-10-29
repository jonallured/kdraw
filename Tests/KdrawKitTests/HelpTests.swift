import KdrawKit
import Testing

struct HelpTests {
    @Test func helpListsEveryCommand() {
        for command in Command.allCases { #expect(Help.text.contains(":\(command.rawValue)")) }
    }

    @Test func helpListsEveryColorLetter() {
        for entry in Palette.entries { #expect(Help.text.contains(entry.name)) }
    }

    @Test func helpCoversEveryTool() {
        for word in ["move", "resize", "turn", "color", "outline", "delete", "flip"] { #expect(Help.text.contains(word)) }
    }
}

struct KeyDocsTests {
    @Test func theKeysDocMatchesHelp() {
        let rows = Help.sections.filter { ["NORMAL", "INSERT", "LAYERS"].contains($0.title) }
            .flatMap(\.rows).map { "\($0.keys): \($0.does)" }
        #expect(rows == Docs.list("KEYS.md"))
    }
}
