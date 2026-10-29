import CoreGraphics
import ImageIO
import KdrawKit
import Testing

struct RenderTests {
    @Test func theExportFormatsAreTheOnesInTheDocs() {
        #expect(ExportFormat.allCases.map(\.rawValue) == Docs.list("EXPORT.md"))
    }

    @Test func aPNGIsTwicePixelsPerUnitOnWhite() throws {
        let drawing = Drawing(width: 300, height: 100, shapes: [
            Shape(.rectangle, center: Point(50, 50), width: 40, height: 40, style: Style(fill: Color(hex: "#d0021b"), stroke: nil)),
        ])
        let data = ExportFormat.png.data(for: drawing)
        let source = try #require(CGImageSourceCreateWithData(data as CFData, nil))
        let image = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
        #expect(image.width == 600 && image.height == 200)
        #expect(image.pixel(100, 100) == [0xd0, 0x02, 0x1b, 255])
        #expect(image.pixel(20, 150) == [255, 255, 255, 255])
    }

    @Test func aLinesFillIsNeverPainted() {
        let line = Shape(.line, center: Point(50, 50), width: 40, style: Style(fill: .black, stroke: nil))
        #expect(Renderer.image(of: Drawing(width: 100, height: 100, shapes: [line])).pixel(100, 100) == [255, 255, 255, 255])
    }
}
