public enum Help {
    public static let sections: [(title: String, rows: [(keys: String, does: String)])] = [
        ("NORMAL", [
            ("h j k l", "move the cursor 10 (H J K L: 1)"),
            ("r o -", "add a rectangle, oval or line"),
            ("i", "change the shape under the cursor"),
            ("d", "duplicate the shape under the cursor"),
            ("u  ⌃R", "undo, redo"),
            ("tab", "layers mode"),
            (":", "command mode"),
        ]),
        ("INSERT", [
            ("m s t", "h j k l move, resize or turn"),
            ("r", "corner radius: h l round a rectangle's corners"),
            ("p", "points: h j k l move a point of the curve"),
            ("n N", "next, previous point"),
            ("v", "corner or smooth point"),
            ("a X", "add a point after, remove the point"),
            ("M", "curve method: Hobby or Catmull-Rom"),
            ("f F", "flip left-right, top-bottom"),
            ("c C", "fill or outline color, then a letter"),
            ("[ ]", "outline thinner, thicker"),
            ("x", "delete the shape"),
            ("esc", "done: back to normal"),
        ]),
        ("LAYERS", [
            ("j k", "down, up the layers and their shapes"),
            ("J K", "move the layer or shape down, up"),
            ("a", "add a layer above"),
            ("x", "delete the layer or shape"),
            ("z", "hide or show the layer"),
            ("R", "rename the layer"),
            ("i", "change the shape"),
            ("d", "duplicate the shape"),
            ("u  ⌃R", "undo, redo"),
            ("esc tab", "back to normal"),
        ]),
        ("COLORS", Palette.entries.map { (String($0.letter), $0.name) }),
        ("COMMANDS", [(":x,y", "move the cursor there")] + Command.allCases.map(\.usage)),
    ]

    public static var text: String {
        let width = sections.flatMap(\.rows).map(\.keys.count).max() ?? 0
        return sections.map { section in
            ([section.title] + section.rows.map { $0.keys.padding(toLength: width + 2, withPad: " ", startingAt: 0) + $0.does })
                .joined(separator: "\n")
        }.joined(separator: "\n\n") + "\n\nany key closes this"
    }
}
