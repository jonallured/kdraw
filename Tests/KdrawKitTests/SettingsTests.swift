import CoreGraphics
import Foundation
import KdrawKit
import Testing

struct SettingsTests {
    @Test func theSettingsAreTheOnesInTheDocs() {
        let docs = Setting.allCases.map { "\($0.rawValue): \(Theme.standard[keyPath: $0.color].hex)" }
        #expect(docs == Docs.list("SETTINGS.md"))
    }

    func defaults() -> UserDefaults {
        let name = "kdraw-tests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    @Test func nothingChosenIsTheStandardTheme() {
        #expect(Theme(defaults: defaults()) == .standard)
    }

    @Test func aChosenColorIsKept() {
        let defaults = defaults()
        defaults.set(Color(hex: "#123456")!, for: .gridlines)
        #expect(Theme(defaults: defaults) == Theme(cursor: Theme.standard.cursor, background: Theme.standard.background,
                                                   gridlines: Color(hex: "#123456")!))
    }

    @Test func aColorThatIsntOneIsIgnored() {
        let defaults = defaults()
        defaults.set("orange", forKey: "cursorColor")
        #expect(Theme(defaults: defaults) == .standard)
    }

    func overlay(_ theme: Theme) -> CGImage {
        let editor = Editor()
        let drawing = editor.screenDrawing
        let context = Renderer.context(width: drawing.width, height: drawing.height, scale: 1)
        Overlay.draw(editor, theme: theme, in: context, unit: 2)
        return context.makeImage()!
    }

    @Test func theCursorAndGridlinesAreDrawnInTheThemesColors() {
        let theme = Theme(cursor: Color(hex: "#00ff00")!, background: .white, gridlines: Color(hex: "#ff0000")!)
        let image = overlay(theme)
        let cursor = Editor().cursor
        #expect(image.pixel(Int(cursor.x) + 14, Int(cursor.y)) == [0, 255, 0, 255])
        #expect(image.pixel(50, 15) == [255, 0, 0, 255])
        let lighter = image.pixel(10, 15)
        #expect(lighter[0] == 255 && (150...155).contains(lighter[1]) && lighter[1] == lighter[2])
    }
}
