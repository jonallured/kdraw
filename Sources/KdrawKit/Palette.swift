public enum Palette {
    public struct Entry: Sendable {
        public let letter: Character
        public let name: String
        public let color: Color?
    }

    public static let entries: [Entry] = [
        Entry(letter: "k", name: "black", color: Color(hex: "#000000")),
        Entry(letter: "w", name: "white", color: Color(hex: "#ffffff")),
        Entry(letter: "a", name: "gray", color: Color(hex: "#9b9b9b")),
        Entry(letter: "r", name: "red", color: Color(hex: "#d0021b")),
        Entry(letter: "o", name: "orange", color: Color(hex: "#f5a623")),
        Entry(letter: "y", name: "yellow", color: Color(hex: "#f8e71c")),
        Entry(letter: "g", name: "green", color: Color(hex: "#7ed321")),
        Entry(letter: "b", name: "blue", color: Color(hex: "#4a90d9")),
        Entry(letter: "p", name: "purple", color: Color(hex: "#9013fe")),
        Entry(letter: "i", name: "pink", color: Color(hex: "#ff8fb1")),
        Entry(letter: "s", name: "skin", color: Color(hex: "#f2c9a0")),
        Entry(letter: "e", name: "brown", color: Color(hex: "#8b572a")),
        Entry(letter: "n", name: "none", color: nil),
    ]

    public static func entry(_ letter: Character) -> Entry? { entries.first { $0.letter == letter } }
}
