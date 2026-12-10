import ImageIO
import XCTest

final class MenuTests: XCTestCase {
    @MainActor func testTheMacOSMenusCannotBeUsedToDraw() throws {
        let kdraw = try Kdraw()
        let drawing = try ["SHAPES.md", "TOOLS.md", "MODES.md", "COMMANDS.md", "COLORS.md"].flatMap(Docs.list)
            .map { $0.lowercased() }
        let titles = kdraw.app.menuBars.menuItems.allElementsBoundByIndex.map { $0.title.lowercased() }
        XCTAssertFalse(titles.isEmpty)
        for title in titles where !title.isEmpty {
            XCTAssertFalse(drawing.contains { $0 == title || $0.hasSuffix(": \(title)") }, title)
        }
    }

    @MainActor func testCommandModeIsNotInTheMacOSMenus() throws {
        let kdraw = try Kdraw()
        XCTAssertFalse(kdraw.app.menuBars.menuBarItems["Help"].exists)
        let recent = Set(kdraw.menu("File", "Open Recent").menus.menuItems.allElementsBoundByIndex.map(\.title))
        let words = kdraw.app.menuBars.menuItems.allElementsBoundByIndex.map(\.title)
            .filter { !recent.contains($0) }
            .flatMap { $0.lowercased().split { !$0.isLetter } }
        for command in try Docs.list("COMMANDS.md") {
            XCTAssertFalse(words.contains { $0 == command }, command)
        }
    }

    @MainActor func testEachExportFormatIsInTheFileMenu() throws {
        let kdraw = try Kdraw()
        for format in try Docs.list("EXPORT.md") {
            XCTAssertTrue(kdraw.menu("File", "Export \(format)…").exists, format)
        }
    }

    @MainActor func testExportingAPNGWritesTheDrawing() throws {
        let kdraw = try Kdraw()
        kdraw.type(":canvas 600x400\n")
        kdraw.type("r")
        kdraw.escape()
        kdraw.choose("File", "Export PNG…")
        kdraw.saveSheet(naming: "exported.png")
        let url = kdraw.folder.appendingPathComponent("exported.png")
        let source = try XCTUnwrap(CGImageSourceCreateWithURL(url as CFURL, nil))
        XCTAssertEqual(CGImageSourceGetType(source) as String?, "public.png")
        let image = try XCTUnwrap(CGImageSourceCreateImageAtIndex(source, 0, nil))
        XCTAssertEqual(Double(image.width) / Double(image.height), 1.5)
    }
}
