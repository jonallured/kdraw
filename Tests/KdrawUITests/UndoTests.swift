import XCTest

final class UndoTests: XCTestCase {
    @MainActor func testUndoInTheEditMenuWalksBackThroughTheChangeHistory() throws {
        let kdraw = try Kdraw()
        kdraw.app.menuBars.menuBarItems["Edit"].click()
        XCTAssertFalse(kdraw.menu("Edit", "Undo").isEnabled)
        kdraw.escape()
        kdraw.type("r")
        kdraw.escape()
        kdraw.type("o")
        kdraw.escape()
        kdraw.choose("Edit", "Undo")
        kdraw.save(as: "undone")
        XCTAssertEqual(try kdraw.shapes(in: "undone").map { $0["type"] as? String }, ["rectangle"])
    }

    @MainActor func testRedoInTheEditMenuMovesForwardAfterUndo() throws {
        let kdraw = try Kdraw()
        kdraw.type("r")
        kdraw.escape()
        kdraw.app.menuBars.menuBarItems["Edit"].click()
        XCTAssertFalse(kdraw.menu("Edit", "Redo").isEnabled)
        kdraw.escape()
        kdraw.choose("Edit", "Undo")
        kdraw.choose("Edit", "Redo")
        kdraw.save(as: "redone")
        XCTAssertEqual(try kdraw.shapes(in: "redone").count, 1)
    }

    @MainActor func testUndoAndRedoKeysWalkTheTimeline() throws {
        let kdraw = try Kdraw()
        kdraw.type("r")
        kdraw.escape()
        kdraw.type("u")
        kdraw.save(as: "keys")
        XCTAssertEqual(try kdraw.shapes(in: "keys").count, 0)
        kdraw.window.typeKey("r", modifierFlags: .control)
        kdraw.command("s")
        XCTAssertEqual(try kdraw.shapes(in: "keys").count, 1)
    }

    @MainActor func testSavingDoesNotChangeTheTimelineInTheOpenWindow() throws {
        let kdraw = try Kdraw()
        kdraw.type("r")
        kdraw.escape()
        kdraw.type("o")
        kdraw.escape()
        kdraw.type("u")
        kdraw.save(as: "timeline")
        XCTAssertEqual(try kdraw.history(of: "timeline").count, 3)
        kdraw.choose("Edit", "Redo")
        kdraw.command("s")
        XCTAssertEqual(try kdraw.history(of: "timeline").count, 4)
        XCTAssertEqual(try kdraw.shapes(in: "timeline").count, 2)
    }

    @MainActor func testANewChangeAfterUndoStartsANewTimeline() throws {
        let kdraw = try Kdraw()
        kdraw.type("r")
        kdraw.escape()
        kdraw.type("u-")
        kdraw.escape()
        kdraw.app.menuBars.menuBarItems["Edit"].click()
        XCTAssertFalse(kdraw.menu("Edit", "Redo").isEnabled)
        kdraw.escape()
    }
}
