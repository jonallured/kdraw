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
        for word in ["move", "resize", "turn", "color", "outline", "delete"] { #expect(Help.text.contains(word)) }
    }
}
