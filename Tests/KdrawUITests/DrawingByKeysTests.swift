import XCTest

final class DrawingByKeysTests: XCTestCase {
    @MainActor func testTheCurrentModeIsAlwaysShownInTheStatusLine() throws {
        let kdraw = try Kdraw()
        XCTAssertTrue(kdraw.status.hasPrefix("NORMAL"))
        kdraw.type("r")
        XCTAssertTrue(kdraw.status.hasPrefix("INSERT"))
        kdraw.escape()
        kdraw.type(":")
        XCTAssertTrue(kdraw.status.hasPrefix("COMMAND"))
    }

    @MainActor func testTheStatusLineSitsAboveTheCommandLine() throws {
        let kdraw = try Kdraw()
        kdraw.type(":grid")
        XCTAssertEqual(kdraw.commandLine, ":grid")
        let status = kdraw.window.staticTexts["status line"].frame
        let commandLine = kdraw.window.staticTexts["command line"].frame
        XCTAssertLessThanOrEqual(status.maxY, commandLine.minY)
    }

    @MainActor func testEscAlwaysReturnsToNormalMode() throws {
        let kdraw = try Kdraw()
        for keys in ["r", ":gr", "o", "-mll"] {
            kdraw.type(keys)
            XCTAssertFalse(kdraw.status.hasPrefix("NORMAL"), keys)
            kdraw.escape()
            XCTAssertTrue(kdraw.status.hasPrefix("NORMAL"), keys)
        }
    }

    @MainActor func testEscWhileWaitingForAColorLetterCancelsTheColorChoiceAndStaysInInsertMode() throws {
        let kdraw = try Kdraw()
        for keys in ["rc", "C"] {
            kdraw.type(keys)
            kdraw.escape()
            XCTAssertTrue(kdraw.status.hasPrefix("INSERT move"), keys)
        }
        kdraw.escape()
        XCTAssertTrue(kdraw.status.hasPrefix("NORMAL"))
    }

    @MainActor func testShapesAreAddedAndChangedWithKeys() throws {
        let kdraw = try Kdraw()
        kdraw.type("r")
        kdraw.escape()
        kdraw.type("lllllo")
        kdraw.type("mll")
        kdraw.escape()
        kdraw.type("-")
        kdraw.type("tlLcr")
        kdraw.escape()
        kdraw.save(as: "keys")
        let shapes = try kdraw.shapes(in: "keys")
        XCTAssertEqual(shapes.map { $0["type"] as? String }, ["rectangle", "oval", "line"])
        XCTAssertEqual(shapes.map { $0["center"] as? [Double] }, [[200, 200], [270, 200], [270, 200]])
        XCTAssertEqual(shapes[2]["rotation"] as? Double, 16)
        XCTAssertEqual(shapes[2]["stroke"] as? String, "#d0021b")
    }

    @MainActor func testAShapeIsDuplicatedWithKeys() throws {
        let kdraw = try Kdraw()
        kdraw.type("ocr")
        kdraw.escape()
        kdraw.type("dll")
        kdraw.escape()
        kdraw.save(as: "copied")
        let shapes = try kdraw.shapes(in: "copied")
        XCTAssertEqual(shapes.map { $0["center"] as? [Double] }, [[200, 200], [230, 210]])
        XCTAssertEqual(shapes.map { $0["fill"] as? String }, ["#d0021b", "#d0021b"])
        XCTAssertEqual(try kdraw.history(of: "copied").map { $0.keys.sorted() }, [["canvas"], ["addLayer"], ["add"], ["add"]])
    }

    @MainActor func testAShapeIsCopiedMirroredWithKeys() throws {
        let kdraw = try Kdraw()
        kdraw.type("rtl")
        kdraw.escape()
        kdraw.type("dflllll")
        kdraw.escape()
        kdraw.save(as: "mirrored")
        let shapes = try kdraw.shapes(in: "mirrored")
        XCTAssertEqual(shapes.map { $0["center"] as? [Double] }, [[200, 200], [260, 210]])
        XCTAssertEqual(shapes.map { $0["rotation"] as? Double }, [15, -15])
    }

    @MainActor func testTheMouseIsNeverInvolvedInDrawing() throws {
        let kdraw = try Kdraw()
        let before = kdraw.status
        kdraw.window.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.2)).click()
        XCTAssertEqual(kdraw.status, before)
        kdraw.type("r")
        let inserting = kdraw.status
        kdraw.window.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.3)).click()
        XCTAssertEqual(kdraw.status, inserting)
    }

    @MainActor func testCommandModeIsDiscoverableViaHelp() throws {
        let kdraw = try Kdraw()
        let help = kdraw.window.staticTexts.containing(NSPredicate(format: "value CONTAINS 'any key closes this'")).firstMatch
        XCTAssertFalse(help.exists)
        kdraw.type(":help\n")
        XCTAssertTrue(help.waitForExistence(timeout: 2))
        for command in try Docs.list("COMMANDS.md") {
            XCTAssertTrue((help.value as? String ?? "").contains(command), command)
        }
        kdraw.type("j")
        XCTAssertTrue(help.waitForNonExistence(timeout: 2))
    }
}
