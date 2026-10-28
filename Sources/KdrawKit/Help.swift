public enum Help {
    public static let sections: [(title: String, rows: [(keys: String, does: String)])] = [
        ("NORMAL", [
            ("h j k l", "move the cursor 10 (H J K L: 1)"),
            ("r o -", "add a rectangle, oval or line"),
            ("i", "change the shape under the cursor"),
            ("u  ⌃R", "undo, redo"),
            (":", "command mode"),
        ]),
        ("INSERT", [
            ("m s t", "h j k l move, resize or turn"),
            ("c C", "fill or outline color, then a letter"),
            ("[ ]", "outline thinner, thicker"),
            ("x", "delete the shape"),
            ("esc", "done: back to normal"),
        ]),
        ("COLORS", Palette.entries.map { (String($0.letter), $0.name) }),
        ("COMMANDS", Command.allCases.map(\.usage)),
    ]

    public static var text: String {
        let width = sections.flatMap(\.rows).map(\.keys.count).max() ?? 0
        return sections.map { section in
            ([section.title] + section.rows.map { $0.keys.padding(toLength: width + 2, withPad: " ", startingAt: 0) + $0.does })
                .joined(separator: "\n")
        }.joined(separator: "\n\n") + "\n\nany key closes this"
    }
}
