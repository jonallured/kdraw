import CoreGraphics
import KdrawKit
import Testing

struct RulersTests {
    @Test func theDrawingFitsBesideTheRulersInsideTheMargin() {
        let frame = Rulers.frame(of: Editor().drawing, in: CGRect(x: 0, y: 0, width: 860, height: 460), rulers: true)
        #expect(frame == CGRect(x: 240, y: 40, width: 400, height: 400))
    }

    @Test func withoutRulersTheDrawingFitsInsideTheMarginAlone() {
        let frame = Rulers.frame(of: Editor().drawing, in: CGRect(x: 0, y: 0, width: 840, height: 440), rulers: false)
        #expect(frame == CGRect(x: 220, y: 20, width: 400, height: 400))
    }

    @Test func rulersAreShownUntilToggledAndArentAChange() {
        #expect(Editor().showsRulers)
        let editor = Editor().type(":rulers<cr>")
        #expect(!editor.showsRulers && editor.changesMade.isEmpty)
        #expect(editor.type(":rulers<cr>").showsRulers)
    }

    @Test func majorMarksAreEvery50WithMinorMarksEvery10() {
        let marks = Rulers.marks(along: 100, scale: 1)
        #expect(marks.map(\.value) == [0, 10, 20, 30, 40, 50, 60, 70, 80, 90, 100])
        #expect(marks.filter(\.major).map(\.value) == [0, 50, 100])
    }

    @Test func marksSpreadOutWhenTheDrawingIsSmallOnScreen() {
        let marks = Rulers.marks(along: 1000, scale: 0.2)
        #expect(marks.filter(\.major).map(\.value) == [0, 250, 500, 750, 1000])
        #expect(marks.count == 21)
    }

    func rulers(cursor: Point, theme: Theme = .standard) -> (CGImage, CGRect) {
        let drawing = Editor().drawing
        let bounds = CGRect(x: 0, y: 0, width: 480, height: 480)
        let frame = Rulers.frame(of: drawing, in: bounds, rulers: true)
        let context = Renderer.context(width: bounds.width, height: bounds.height, scale: 1)
        Rulers.draw(cursor: cursor, of: drawing, at: frame, in: bounds, theme: theme, in: context)
        return (context.makeImage()!, frame)
    }

    @Test func theCursorIsMarkedOnBothRulersInTheCursorColor() {
        let theme = Theme(cursor: Color(hex: "#00ff00")!, background: .white, gridlines: .black)
        let cursor = Point(120, 300)
        let (image, frame) = rulers(cursor: cursor, theme: theme)
        let x = Int(frame.minX + cursor.x * frame.width / 400), y = Int(frame.minY + cursor.y * frame.height / 400)
        #expect(image.pixel(x, Int(Rulers.thickness) - 2) == [0, 255, 0, 255])
        #expect(image.pixel(Int(Rulers.thickness) - 2, y) == [0, 255, 0, 255])
        #expect(image.pixel(x + 40, Int(Rulers.thickness) - 2) != [0, 255, 0, 255])
    }

    @Test func theMarkerMovesWithTheCursor() {
        let (here, frame) = rulers(cursor: Point(120, 300))
        let (there, _) = rulers(cursor: Point(130, 300))
        let x = Int(frame.minX + 130 * frame.width / 400)
        #expect(here.pixel(x, Int(Rulers.thickness) - 2) != there.pixel(x, Int(Rulers.thickness) - 2))
    }
}
