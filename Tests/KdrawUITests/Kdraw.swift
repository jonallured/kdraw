import XCTest

@MainActor
struct Kdraw {
    let app = XCUIApplication()
    let folder: URL

    init() throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        app.launchArguments = ["-ApplePersistenceIgnoreState", "YES"]
        app.launch()
        XCTAssertTrue(window.waitForExistence(timeout: 5))
    }

    var window: XCUIElement { app.windows.element(boundBy: 0) }

    func titled(_ document: String) -> NSPredicate {
        NSPredicate(format: "title IN %@", [document, "\(document).kdraw"])
    }

    func window(of document: String) -> XCUIElement {
        app.windows.matching(titled(document)).firstMatch
    }

    var status: String { window.staticTexts["status line"].value as? String ?? "" }
    var commandLine: String { window.staticTexts["command line"].value as? String ?? "" }

    func type(_ text: String) { window.typeText(text) }
    func escape() { window.typeKey(.escape, modifierFlags: []) }
    func tab() { window.typeKey(.tab, modifierFlags: []) }

    var drawer: XCUIElement { window.groups["layers drawer"] }
    var rows: [String] {
        window.staticTexts.matching(identifier: "layers row").allElementsBoundByIndex.map { $0.value as? String ?? "" }
    }
    func command(_ key: String, _ modifiers: XCUIElement.KeyModifierFlags = []) {
        window.typeKey(key, modifierFlags: modifiers.union(.command))
    }

    func menu(_ title: String, _ item: String) -> XCUIElement {
        app.menuBars.menuBarItems[title].menus.menuItems[item]
    }

    func choose(_ title: String, _ item: String) {
        app.menuBars.menuBarItems[title].click()
        menu(title, item).click()
    }

    func saveSheet(naming name: String) {
        let sheet = window.sheets["save-panel"]
        XCTAssertTrue(sheet.waitForExistence(timeout: 5))
        sheet.typeKey("g", modifierFlags: [.command, .shift])
        XCTAssertTrue(sheet.textFields["PathTextField"].waitForExistence(timeout: 5))
        sheet.typeText(folder.path + "\n")
        let field = sheet.textFields["saveAsNameTextField"]
        field.typeKey("a", modifierFlags: .command)
        field.typeText(name)
        sheet.buttons["OKButton"].click()
        XCTAssertTrue(sheet.waitForNonExistence(timeout: 5))
    }

    func save(as name: String) {
        command("s")
        saveSheet(naming: name)
        XCTAssertTrue(window(of: name).waitForExistence(timeout: 5))
    }

    func json(_ name: String, _ file: String) throws -> [String: Any] {
        let url = folder.appendingPathComponent("\(name).kdraw/\(file)")
        let data = try Data(contentsOf: url)
        return try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    func layers(in name: String) throws -> [[String: Any]] {
        try XCTUnwrap(try json(name, "drawing.json")["layers"] as? [[String: Any]])
    }

    func shapes(in name: String) throws -> [[String: Any]] {
        try layers(in: name).flatMap { try XCTUnwrap($0["shapes"] as? [[String: Any]]) }
    }

    func history(of name: String) throws -> [[String: Any]] {
        try XCTUnwrap(try json(name, "changes.json")["history"] as? [[String: Any]])
    }
}
