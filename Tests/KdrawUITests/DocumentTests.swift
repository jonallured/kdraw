import XCTest

final class DocumentTests: XCTestCase {
    @MainActor func testWhatIsOnScreenIsWhatIsSaved() throws {
        let kdraw = try Kdraw()
        kdraw.type("r")
        kdraw.escape()
        kdraw.save(as: "drawn")
        let shapes = try kdraw.shapes(in: "drawn")
        XCTAssertEqual(shapes.count, 1)
        XCTAssertEqual(shapes[0]["size"] as? [Double], [100, 60])
        XCTAssertEqual(try kdraw.history(of: "drawn").map { $0.keys.sorted() }, [["canvas"], ["addLayer"], ["add"]])
    }

    @MainActor func testWhatIsOnScreenIsSavedExceptWhileInInsertMode() throws {
        let kdraw = try Kdraw()
        kdraw.type("r")
        kdraw.save(as: "inserting")
        XCTAssertEqual(try kdraw.shapes(in: "inserting").count, 0)
        XCTAssertTrue(kdraw.status.hasPrefix("INSERT"))
    }

    @MainActor func testClosingASavedDocumentKeepsWhatIsOnScreen() throws {
        let kdraw = try Kdraw()
        kdraw.save(as: "kept")
        kdraw.type("o")
        kdraw.escape()
        kdraw.command("w")
        XCTAssertTrue(kdraw.app.windows["kept.kdraw"].waitForNonExistence(timeout: 5))
        XCTAssertEqual(try kdraw.shapes(in: "kept").map { $0["type"] as? String }, ["oval"])
    }

    @MainActor func testClosingANewDocumentWithADrawingAsksWhetherToKeepIt() throws {
        let kdraw = try Kdraw()
        kdraw.type("r")
        kdraw.escape()
        kdraw.command("w")
        let sheet = kdraw.window.sheets["save-panel"]
        XCTAssertTrue(sheet.waitForExistence(timeout: 5))
        sheet.buttons["DontSaveButton"].click()
        XCTAssertTrue(kdraw.app.windows["Untitled"].waitForNonExistence(timeout: 5))
    }

    @MainActor func testClosingAnUntouchedNewDocumentDoesNotAsk() throws {
        let kdraw = try Kdraw()
        kdraw.command("w")
        XCTAssertTrue(kdraw.app.windows["Untitled"].waitForNonExistence(timeout: 5))
    }

    @MainActor func testOpenRecentReopensASavedDocument() throws {
        let kdraw = try Kdraw()
        let name = "recent-" + UUID().uuidString.prefix(8)
        kdraw.type("lr")
        kdraw.escape()
        kdraw.save(as: name)
        kdraw.command("w")
        XCTAssertTrue(kdraw.app.windows["\(name).kdraw"].waitForNonExistence(timeout: 5))
        kdraw.app.menuBars.menuBarItems["File"].click()
        kdraw.menu("File", "Open Recent").hover()
        kdraw.menu("File", "Open Recent").menus.menuItems["\(name).kdraw"].click()
        XCTAssertTrue(kdraw.app.windows["\(name).kdraw"].waitForExistence(timeout: 5))
        kdraw.type("i")
        XCTAssertTrue(kdraw.status.hasSuffix("rectangle 100×60 at 210, 200"), kdraw.status)
    }

    @MainActor func testTwoWindowsKeepTheirOwnDrawings() throws {
        let kdraw = try Kdraw()
        kdraw.command("n")
        let second = kdraw.app.windows["Untitled 2"]
        XCTAssertTrue(second.waitForExistence(timeout: 5))
        second.typeText("lllr")
        XCTAssertTrue((second.staticTexts["status line"].value as? String ?? "").hasPrefix("INSERT"))
        let first = kdraw.app.windows["Untitled"]
        XCTAssertEqual(first.staticTexts["status line"].value as? String, "NORMAL  ·  cursor 200, 200")
    }
}
