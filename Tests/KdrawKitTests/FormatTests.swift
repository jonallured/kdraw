import Foundation
import KdrawKit
import Testing

struct FormatTests {
    let shapes = [
        Shape(.rectangle, center: Point(100, 80), width: 40, height: 20, rotation: 15,
              style: Style(fill: Color(hex: "#d0021b"), stroke: nil, strokeWidth: 3)),
        Shape(.oval, center: Point(50.5, 60), width: 30, height: 10, style: Style(fill: Color(hex: "#4a90d980"))),
        Shape(.line, center: Point(200, 200), width: 100, rotation: -30, style: Style(strokeWidth: 2)),
    ]

    func document() -> KdrawKit.Document {
        var history = History()
        for shape in shapes { history.record(.add(shape)) }
        history.record(.canvas(width: 300, height: 250))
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
        #expect(Set(drawing.keys) == ["version", "canvas", "shapes"])
        let changes = try #require(JSONSerialization.jsonObject(with: files["changes.json"]!) as? [String: Any])
        #expect(Set(changes.keys) == ["version", "history"])
        #expect((changes["history"] as? [Any])?.count == 5)
    }

    @Test func otherFilesInADocumentAreIgnored() throws {
        var files = Format.files(for: document())
        files["thumbnail.png"] = Data([1, 2, 3])
        #expect(try Format.document(from: files) == document())
    }

    @Test func aHistoryThatDoesntReplayToTheDrawingIsRefused() {
        var document = document()
        document.drawing.shapes.removeLast()
        #expect(throws: FormatError("changes.json", "history", "doesn't replay to the drawing")) {
            try Format.document(from: Format.files(for: document))
        }
    }

    static let drawing = #"{"version": 1, "canvas": [400, 400], "shapes": []}"#
    static let changes = #"{"version": 1, "history": [{"canvas": [400, 400]}]}"#

    static let badFiles: [(String?, String?, String)] = [
        (nil, changes, "drawing.json: missing"),
        (drawing, nil, "changes.json: missing"),
        ("nope", changes, "drawing.json: not JSON"),
        ("[]", changes, "drawing.json: expected an object"),
        (#"{"version": 2, "canvas": [400, 400], "shapes": [], "zoom": 2}"#, changes, "drawing.json: version: must be 1"),
        (drawing, #"{"version": 2, "history": []}"#, "changes.json: version: must be 1"),
        (#"{"version": 1, "canvas": [400, 400]}"#, changes, "drawing.json: shapes: missing"),
        (#"{"version": 1, "canvas": [400, 400], "shapes": [], "zoom": 2}"#, changes, "drawing.json: zoom: unknown key"),
        (#"{"version": 1, "canvas": [0, 400], "shapes": []}"#, changes, "drawing.json: canvas: must be more than 0 each way"),
        (drawing, #"{"version": 1, "history": [{"add": {"type": "star"}}]}"#,
         #"changes.json: history[0].add.type: "star" isn't a shape: line, rectangle, oval"#),
        (drawing, #"{"version": 1, "history": [{"move": 0}]}"#,
         "changes.json: history[0].move: isn't a change: add, update, delete or canvas"),
        (drawing, #"{"version": 1, "history": []}"#, "changes.json: history[0]: must be a canvas change"),
        (drawing, #"{"version": 1, "history": [{"canvas": [400, 400]}, {"delete": 0}]}"#,
         "changes.json: history[1]: can't be applied to the drawing before it"),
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
