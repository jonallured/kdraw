import KdrawKit
import Testing

struct ShapeTests {
    @Test func onlyTheShapesInTheDocsAreSupported() {
        #expect(ShapeKind.allCases.map(\.rawValue) == Docs.list("SHAPES.md"))
    }

    @Test func aLineHasNoHeight() {
        #expect(Shape(.line, center: Point(0, 0), width: 10, height: 5).height == 0)
    }

    @Test func colorsReadSixOrEightHexDigits() {
        #expect(Color(hex: "#FFaa00")?.hex == "#ffaa00")
        #expect(Color(hex: "#ffaa0080")?.alpha == 128)
        #expect(Color(hex: "#ff0000ff")?.hex == "#ff0000")
        #expect(Color(hex: "ffaa00") == nil)
        #expect(Color(hex: "#+fffff") == nil)
    }
}
