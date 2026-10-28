import CoreGraphics
import ImageIO
import KdrawKit
import Testing

struct RenderTests {
    @Test func theExportFormatsAreTheOnesInTheDocs() {
        #expect(ExportFormat.allCases.map(\.rawValue) == Docs.list("EXPORT.md"))
    }

    func pixel(_ image: CGImage, _ x: Int, _ y: Int) -> [UInt8] {
        var bytes = [UInt8](repeating: 0, count: 4)
        bytes.withUnsafeMutableBytes { buffer in
            let context = CGContext(data: buffer.baseAddress, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                                    space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
            context.draw(image, in: CGRect(x: -x, y: y - image.height + 1, width: image.width, height: image.height))
        }
        return bytes
    }

    @Test func aPNGIsTwicePixelsPerUnitOnWhite() throws {
        let drawing = Drawing(width: 300, height: 100, shapes: [
            Shape(.rectangle, center: Point(50, 50), width: 40, height: 40, style: Style(fill: Color(hex: "#d0021b"), stroke: nil)),
        ])
        let data = ExportFormat.png.data(for: drawing)
        let source = try #require(CGImageSourceCreateWithData(data as CFData, nil))
        let image = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
        #expect(image.width == 600 && image.height == 200)
        #expect(pixel(image, 100, 100) == [0xd0, 0x02, 0x1b, 255])
        #expect(pixel(image, 20, 150) == [255, 255, 255, 255])
    }

    @Test func aLinesFillIsNeverPainted() {
        let line = Shape(.line, center: Point(50, 50), width: 40, style: Style(fill: .black, stroke: nil))
        #expect(pixel(Renderer.image(of: Drawing(width: 100, height: 100, shapes: [line])), 100, 100) == [255, 255, 255, 255])
    }
}
