import XCTest

final class LayersTests: XCTestCase {
    @MainActor func testTabOpensTheLayersDrawerOnTheLeftOfTheDocument() throws {
        let kdraw = try Kdraw()
        XCTAssertFalse(kdraw.drawer.exists)
        kdraw.tab()
        XCTAssertTrue(kdraw.drawer.waitForExistence(timeout: 2))
        XCTAssertTrue(kdraw.status.hasPrefix("LAYERS"))
        XCTAssertEqual(kdraw.drawer.frame.minX, kdraw.window.frame.minX, accuracy: 1)
        XCTAssertGreaterThan(kdraw.drawer.frame.height, kdraw.window.frame.height - 100)
        XCTAssertEqual(kdraw.rows, ["Layer 1"])
        kdraw.escape()
        XCTAssertTrue(kdraw.status.hasPrefix("NORMAL"))
        XCTAssertTrue(kdraw.drawer.exists)
        kdraw.type(":layers\n")
        XCTAssertTrue(kdraw.drawer.waitForNonExistence(timeout: 2))
    }

    @MainActor func testTheDrawerShowsEachLayersShapesTopFirst() throws {
        let kdraw = try Kdraw()
        kdraw.type("r")
        kdraw.escape()
        kdraw.tab()
        kdraw.type("a")
        kdraw.escape()
        kdraw.type("o")
        XCTAssertEqual(kdraw.rows, ["Layer 2", "oval 80×80 at 200, 200", "Layer 1", "rectangle 100×60 at 200, 200"])
    }

    @MainActor func testLayersAreSavedAndUndoable() throws {
        let kdraw = try Kdraw()
        kdraw.tab()
        kdraw.type("a")
        kdraw.escape()
        kdraw.type("r")
        kdraw.escape()
        kdraw.tab()
        kdraw.type("kz")
        kdraw.save(as: "layered")
        let layers = try kdraw.layers(in: "layered")
        XCTAssertEqual(layers.map { $0["name"] as? String }, ["Layer 1", "Layer 2"])
        XCTAssertEqual(layers.map { $0["hidden"] as? Bool }, [false, true])
        XCTAssertEqual(layers.map { ($0["shapes"] as? [Any])?.count }, [0, 1])
        XCTAssertEqual(try kdraw.history(of: "layered").map { $0.keys.sorted() },
                       [["canvas"], ["addLayer"], ["addLayer"], ["add"], ["hideLayer"]])
        XCTAssertEqual(kdraw.rows.first, "Layer 2 (hidden)")
        kdraw.command("z")
        kdraw.command("s")
        XCTAssertEqual(try kdraw.layers(in: "layered").map { $0["hidden"] as? Bool }, [false, false])
    }
}
