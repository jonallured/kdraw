import Foundation
import KdrawKit
import Testing

struct FormatTests {
    let shapes = [
        Shape(.rectangle, center: Point(100, 80), width: 40, height: 20, rotation: 15,
              style: Style(fill: Color(hex: "#d0021b"), stroke: nil, strokeWidth: 3)),
        Shape(.rectangle, center: Point(150, 80), width: 40, height: 20, radius: 6.5),
        Shape(.oval, center: Point(50.5, 60), width: 30, height: 10, style: Style(fill: Color(hex: "#4a90d980"))),
        Shape(.line, center: Point(200, 200), width: 100, rotation: -30, style: Style(strokeWidth: 2)),
        Shape(Curve([CurvePoint(Point(10, 10), corner: true), CurvePoint(Point(50, 0)), CurvePoint(Point(90, 10.5))],
                    closed: true), style: Style(fill: Color(hex: "#7ed321"))),
        Shape(Curve([CurvePoint(Point(0, 100)), CurvePoint(Point(40, 60))], closed: false, method: .catmullRom)),
    ]

    func document() -> KdrawKit.Document {
        var history = History()
        for shape in shapes { history.record(.add(shape, layer: 0)) }
        history.record(.canvas(width: 300, height: 250))
        for change: Change in [
            .addLayer(at: 1, name: "sky"), .moveShape(from: Place(0, 1), to: Place(1, 0)), .hideLayer(0, hidden: true),
            .renameLayer(0, name: "ground"), .addLayer(at: 0, name: "gone"), .moveLayer(from: 0, to: 2),
            .deleteLayer(2), .update(Place(1, 0), shape: shapes[0]),
        ] { history.record(change) }
        return KdrawKit.Document(drawing: history.drawing, history: history.saved)
    }

    @Test func aDocumentReadsBackAsItWasWritten() throws {
        let files = Format.files(for: document())
        #expect(try Format.document(from: files) == document())
        #expect(Format.files(for: try Format.document(from: files)) == files)
    }

    @Test func aDocumentIsADrawingFileAndAChangesFile() throws {
        let files = Format.files(for: document())
        #expect(Set(files.keys) == ["drawing.json", "changes.json"])
        let drawing = try #require(JSONSerialization.jsonObject(with: files["drawing.json"]!) as? [String: Any])
        #expect(Set(drawing.keys) == ["version", "canvas", "layers"])
        let changes = try #require(JSONSerialization.jsonObject(with: files["changes.json"]!) as? [String: Any])
        #expect(Set(changes.keys) == ["version", "history"])
        #expect((changes["history"] as? [Any])?.count == 17)
    }

    @Test func otherFilesInADocumentAreIgnored() throws {
        var files = Format.files(for: document())
        files["thumbnail.png"] = Data([1, 2, 3])
        #expect(try Format.document(from: files) == document())
    }

    @Test func aHistoryThatDoesntReplayToTheDrawingIsRefused() {
        var document = document()
        document.drawing.layers[0].shapes.removeLast()
        #expect(throws: FormatError("changes.json", "history", "doesn't replay to the drawing")) {
            try Format.document(from: Format.files(for: document))
        }
    }

    static let layers = #""layers": [{"name": "Layer 1", "hidden": false, "shapes": []}]"#
    static let drawing = #"{"version": 2, "canvas": [400, 400], "# + layers + "}"
    static let start = #"{"canvas": [400, 400]}, {"addLayer": {"index": 0, "name": "Layer 1"}}"#
    static let changes = #"{"version": 2, "history": ["# + start + "]}"
    static let rectangle = #"{"type": "rectangle", "center": [0, 0], "size": [1, 1], "rotation": 0, "fill": "none", "stroke": "none", "strokeWidth": 1}"#

    static func curve(_ keys: String) -> String {
        #"{"version": 2, "history": [{"add": {"layer": 0, "shape": {"type": "curve", "# + keys + "}}}]}"
    }

    static let twoPoints = #""points": [{"at": [0, 0], "corner": false}, {"at": [9, 9], "corner": false}]"#

    static let badFiles: [(String?, String?, String)] = [
        (nil, changes, "drawing.json: missing"),
        (drawing, nil, "changes.json: missing"),
        ("nope", changes, "drawing.json: not JSON"),
        ("[]", changes, "drawing.json: expected an object"),
        (#"{"version": 1, "canvas": [400, 400], "shapes": []}"#, changes, "drawing.json: version: must be 2"),
        (drawing, #"{"version": 1, "history": []}"#, "changes.json: version: must be 2"),
        (#"{"version": 2, "canvas": [400, 400]}"#, changes, "drawing.json: layers: missing"),
        (#"{"version": 2, "canvas": [400, 400], "# + layers + #", "zoom": 2}"#, changes, "drawing.json: zoom: unknown key"),
        (#"{"version": 2, "canvas": [0, 400], "# + layers + "}", changes, "drawing.json: canvas: must be more than 0 each way"),
        (#"{"version": 2, "canvas": [400, 400], "layers": []}"#, changes, "drawing.json: layers: must have at least one layer"),
        (#"{"version": 2, "canvas": [400, 400], "layers": [{"name": "", "hidden": false, "shapes": []}]}"#, changes,
         "drawing.json: layers[0].name: can't be empty"),
        (#"{"version": 2, "canvas": [400, 400], "layers": [{"name": "a", "hidden": 0, "shapes": []}]}"#, changes,
         "drawing.json: layers[0].hidden: expected true or false"),
        (#"{"version": 2, "canvas": [400, 400], "layers": [{"name": "a", "hidden": false, "shapes": [{"type": "star"}]}]}"#,
         changes, #"drawing.json: layers[0].shapes[0].type: "star" isn't a shape: line, rectangle, oval, curve"#),
        (drawing, #"{"version": 2, "history": [{"add": {"layer": 0, "shape": {"type": "star"}}}]}"#,
         #"changes.json: history[0].add.shape.type: "star" isn't a shape: line, rectangle, oval, curve"#),
        (drawing, #"{"version": 2, "history": [{"add": "# + rectangle + "}]}",
         "changes.json: history[0].add.center: unknown key"),
        (drawing, #"{"version": 2, "history": [{"add": {"layer": 0, "shape": "# + rectangle.dropLast() + #", "radius": -1}}}]}"#,
         "changes.json: history[0].add.shape.radius: can't be negative"),
        (drawing, #"{"version": 2, "history": [{"add": {"layer": 0, "shape": "#
            + rectangle.replacingOccurrences(of: "rectangle", with: "oval").dropLast() + #", "radius": 1}}}]}"#,
         "changes.json: history[0].add.shape.radius: unknown key"),
        (drawing, curve(twoPoints + #", "closed": true, "method": "hobby", "fill": "none", "stroke": "none", "strokeWidth": 1"#),
         "changes.json: history[0].add.shape.points: a closed curve needs at least 3"),
        (drawing, curve(twoPoints + #", "closed": false, "method": "bezier", "stroke": "none", "strokeWidth": 1"#),
         #"changes.json: history[0].add.shape.method: "bezier" isn't a method: hobby, catmullRom"#),
        (drawing, curve(twoPoints + #", "closed": false, "method": "hobby", "fill": "none", "stroke": "none", "strokeWidth": 1"#),
         "changes.json: history[0].add.shape.fill: unknown key"),
        (drawing, curve(#""points": [{"at": [0, 0]}, {"at": [9, 9]}], "closed": false, "method": "hobby", "stroke": "none", "strokeWidth": 1"#),
         "changes.json: history[0].add.shape.points[0].corner: missing"),
        (drawing, #"{"version": 2, "history": [{"move": 0}]}"#,
         "changes.json: history[0].move: isn't a change: add, update, delete, moveShape, addLayer, deleteLayer, "
             + "moveLayer, renameLayer, hideLayer, canvas"),
        (drawing, #"{"version": 2, "history": [{"delete": 0}]}"#,
         "changes.json: history[0].delete: expected a layer and an index"),
        (drawing, #"{"version": 2, "history": [{"addLayer": {"index": 1, "name": ""}}]}"#,
         "changes.json: history[0].addLayer.name: can't be empty"),
        (drawing, #"{"version": 2, "history": []}"#, "changes.json: history[0]: must be a canvas change"),
        (drawing, #"{"version": 2, "history": [{"canvas": [400, 400]}]}"#, "changes.json: history[1]: must add the first layer"),
        (drawing, #"{"version": 2, "history": ["# + start + #", {"delete": [0, 0]}]}"#,
         "changes.json: history[2]: can't be applied to the drawing before it"),
        (drawing, #"{"version": 2, "history": ["# + start + #", {"deleteLayer": 0}]}"#,
         "changes.json: history[2]: can't be applied to the drawing before it"),
    ]

    @Test(arguments: badFiles)
    func badDocumentsAreRefusedSayingWhere(drawing: String?, changes: String?, message: String) {
        var files: [String: Data] = [:]
        files["drawing.json"] = drawing.map { Data($0.utf8) }
        files["changes.json"] = changes.map { Data($0.utf8) }
        do {
            _ = try Format.document(from: files)
            Issue.record("read \(files)")
        } catch {
            #expect(error.description == message)
        }
    }
}
