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
