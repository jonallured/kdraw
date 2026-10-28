import KdrawKit
import Testing

struct KdrawTests {
    @Test func theFormatIsVersionOne() {
        #expect(Kdraw.formatVersion == 1)
    }
}
