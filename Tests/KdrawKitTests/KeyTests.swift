import KdrawKit
import Testing

struct KeyTests {
    @Test func vimNotationParses() {
        #expect(Key.parse("r<cr><Esc><space><lt><S-left><down><C-r><bs><tab>") == [
            .char("r"), .enter, .escape, .char(" "), .char("<"), .arrow(.left, shifted: true),
            .arrow(.down, shifted: false), .control("r"), .backspace, .tab,
        ])
        #expect(Key.parse("<nope>") == nil)
    }

    @Test func notationRoundTrips() {
        let text = "r<cr><S-up>:canvas<space>300<cr><C-r><lt>"
        #expect(Key.parse(text)!.map(\.notation).joined() == text)
    }
}

struct KeyEventTests {
    @Test func keyPressesBecomeKeys() {
        #expect(KeyEvent.key(characters: "\r", keyCode: 36) == .enter)
        #expect(KeyEvent.key(characters: "\u{1b}", keyCode: 53) == .escape)
        #expect(KeyEvent.key(characters: "\u{7f}", keyCode: 51) == .backspace)
        #expect(KeyEvent.key(characters: "L", keyCode: 37, shift: true) == .char("L"))
        #expect(KeyEvent.key(characters: "\u{f702}", keyCode: 123, shift: true) == .arrow(.left, shifted: true))
        #expect(KeyEvent.key(characters: "\u{12}", keyCode: 15, control: true) == .control("r"))
        #expect(KeyEvent.key(characters: " ", keyCode: 49) == .char(" "))
    }

    @Test func commandKeysBelongToTheMenus() {
        #expect(KeyEvent.key(characters: "z", keyCode: 6, command: true) == nil)
    }

    @Test func functionKeysDontReachTheEditor() {
        #expect(KeyEvent.key(characters: "\u{f704}", keyCode: 122) == nil)
    }
}
