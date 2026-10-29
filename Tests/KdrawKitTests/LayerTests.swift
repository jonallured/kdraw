import KdrawKit
import Testing

struct LayerTests {
    let box = Shape(.rectangle, center: Point(100, 100), width: 40, height: 20)
    let ring = Shape(.oval, center: Point(50, 60), width: 30, height: 30)

    @Test func aNewDocumentHasOneEmptyLayerFromItsHistory() {
        #expect(History().drawing.layers == [Layer("Layer 1")])
        #expect(History().changes.last == .addLayer(at: 0, name: "Layer 1"))
    }

    @Test func layersAreAddedMovedRenamedHiddenAndDeleted() throws {
        let drawing = try Drawing.replaying([
            .addLayer(at: 0, name: "Layer 1"), .addLayer(at: 1, name: "sky"), .addLayer(at: 0, name: "ground"), .moveLayer(from: 0, to: 2),
            .renameLayer(0, name: "middle"), .hideLayer(1, hidden: true), .deleteLayer(2),
        ])
        #expect(drawing.layers == [Layer("middle"), Layer("sky", hidden: true)])
    }

    @Test func movingAShapeTakesItOutThenPutsItIn() throws {
        let drawing = try Drawing.replaying([
            .addLayer(at: 0, name: "Layer 1"), .add(box, layer: 0), .add(ring, layer: 0), .addLayer(at: 1, name: "top"),
            .moveShape(from: Place(0, 0), to: Place(0, 1)), .moveShape(from: Place(0, 0), to: Place(1, 0)),
        ])
        #expect(drawing.layers.map(\.shapes) == [[box], [ring]])
    }

    @Test(arguments: [
        Change.deleteLayer(0), .moveLayer(from: 0, to: 1), .addLayer(at: 2, name: "far"), .addLayer(at: 0, name: ""),
        .renameLayer(0, name: ""), .hideLayer(1, hidden: true), .add(Shape(.line, center: Point(0, 0), width: 1), layer: 1),
        .moveShape(from: Place(0, 0), to: Place(0, 0)),
    ])
    func changesThatDontFitTheLayersCantBeApplied(change: Change) {
        #expect(Drawing(shapes: []).applying(change) == nil)
    }

    @Test func hiddenLayersArentDrawnOrHit() {
        let drawing = Drawing(layers: [Layer("a", shapes: [box]), Layer("b", hidden: true, shapes: [box])])
        #expect(drawing.visibleShapes == [box])
        #expect(drawing.topShape(at: box.center) == Place(0, 0))
    }
}

struct LayersModeTests {
    @Test func tabOpensLayersModeAndTheDrawer() {
        let editor = Editor().type("<tab>")
        #expect(editor.mode == .layers && editor.showsLayers)
        #expect(editor.status == "LAYERS  ·  cursor 200, 200  ·  Layer 1")
        editor.type("<esc>")
        #expect(editor.mode == .normal && editor.showsLayers)
        #expect(Editor().type("<tab><tab>").mode == .normal)
    }

    @Test func theLayersCommandShowsAndHidesTheDrawerAndIsntAChange() {
        let editor = Editor().type(":layers<cr>")
        #expect(editor.showsLayers && editor.changesMade.isEmpty)
        #expect(!editor.type(":layers<cr>").showsLayers)
        #expect(Editor().type("<tab>:layers<cr>").mode == .normal)
    }

    @Test func theRowsListTheLayersTopFirstEachWithItsShapesTopFirst() {
        let editor = Editor().type("r<esc>o<esc><tab>a<esc>-<esc>")
        #expect(editor.rows == [.layer(1), .shape(Place(1, 0)), .layer(0), .shape(Place(0, 1)), .shape(Place(0, 0))])
        #expect(editor.rows.map(editor.title(of:)) == [
            "Layer 2", "line 100 at 200, 200", "Layer 1", "oval 80×80 at 200, 200", "rectangle 100×60 at 200, 200",
        ])
    }

    @Test func newShapesGoOnTopOfTheCurrentLayer() {
        let editor = Editor().type("r<esc><tab>ajj<esc>o<esc>")
        #expect(editor.drawing.layers.map { $0.shapes.map(\.kind) } == [[.rectangle, .oval], []])
        #expect(editor.history.changes.last == .add(Shape(.oval, center: Point(200, 200), width: 80, height: 80), layer: 0))
    }

    @Test func jAndKMoveTheSelectionAndItsLayerIsCurrent() {
        let editor = Editor().type("r<esc><tab>a")
        #expect(editor.selection == .layer(1))
        editor.type("j")
        #expect(editor.selection == .layer(0) && editor.currentLayer == 0)
        editor.type("jjj")
        #expect(editor.selection == .shape(Place(0, 0)))
        #expect(editor.status.hasSuffix("rectangle 100×60 at 200, 200 on Layer 1"))
        editor.type("kkkk")
        #expect(editor.selection == .layer(1) && editor.currentLayer == 1)
    }

    @Test func addingALayerPutsItAboveTheCurrentOneWithANameNotTaken() {
        let editor = Editor().type("<tab>aajaa")
        #expect(editor.drawing.layers.map(\.name) == ["Layer 1", "Layer 2", "Layer 4", "Layer 5", "Layer 3"])
        #expect(editor.selection == .layer(3))
    }

    @Test func shiftedJAndKMoveALayer() {
        let editor = Editor().type("<tab>:name base<cr>aJ")
        #expect(editor.drawing.layers.map(\.name) == ["Layer 2", "base"])
        #expect(editor.selection == .layer(0))
        #expect(editor.type("J").status.hasSuffix("already at the bottom"))
        #expect(editor.history.changes.last == .moveLayer(from: 1, to: 0))
    }

    @Test func shiftedJAndKMoveAShapeAndAcrossLayers() {
        let editor = Editor().type("r<esc>o<esc><tab>J")
        #expect(editor.drawing.layers[0].shapes.map(\.kind) == [.oval, .rectangle])
        #expect(editor.selection == .shape(Place(0, 0)))
        editor.type("ajj")
        #expect(editor.selection == .shape(Place(0, 1)))
        editor.type("K")
        #expect(editor.drawing.layers.map { $0.shapes.map(\.kind) } == [[.oval], [.rectangle]])
        #expect(editor.selection == .shape(Place(1, 0)))
        #expect(editor.type("K").status.hasSuffix("already at the top"))
        editor.type("J")
        #expect(editor.drawing.layers.map { $0.shapes.map(\.kind) } == [[.oval, .rectangle], []])
        #expect(editor.history.changes.last == .moveShape(from: Place(1, 0), to: Place(0, 1)))
    }

    @Test func openingLayersModeKeepsTheShapeLastDrawnSelected() {
        #expect(Editor().type("r<esc>o<esc><tab>").selection == .shape(Place(0, 1)))
    }

    @Test func xDeletesALayerWithItsShapesButNeverTheLast() {
        let editor = Editor().type("<tab>x")
        #expect(editor.status.hasSuffix("a drawing always has a layer"))
        editor.type("a<esc>r<esc><tab>kx")
        #expect(editor.drawing.layers == [Layer("Layer 1")])
        #expect(editor.history.changes.last == .deleteLayer(1))
        #expect(editor.selection == .layer(0))
    }

    @Test func xDeletesTheSelectedShape() {
        let editor = Editor().type("r<esc>o<esc><tab>jjx")
        #expect(editor.drawing.visibleShapes.map(\.kind) == [.oval])
        #expect(editor.selection == .shape(Place(0, 0)))
        editor.type("x")
        #expect(editor.selection == .layer(0))
    }

    @Test func zHidesAndShowsTheLayer() {
        let editor = Editor().type("r<esc><tab>z")
        #expect(editor.drawing.layers[0].hidden && editor.drawing.visibleShapes.isEmpty)
        #expect(editor.title(of: .layer(0)) == "Layer 1 (hidden)")
        #expect(editor.history.changes.last == .hideLayer(0, hidden: true))
        #expect(!editor.type("z").drawing.layers[0].hidden)
    }

    @Test func aHiddenLayerTakesNoNewShapesAndItsShapesCantBeChanged() {
        let editor = Editor().type("r<esc><tab>z<esc>")
        #expect(editor.type("o").mode == .normal && editor.status.hasSuffix("Layer 1 is hidden"))
        #expect(editor.type("i").status.hasSuffix("nothing under the cursor"))
        #expect(editor.type("<tab>ji").status.hasSuffix("Layer 1 is hidden"))
    }

    @Test func iChangesTheSelectedShapeWithTheCursorOnIt() {
        let editor = Editor().type("r<esc>lllll<tab>ji")
        #expect(editor.mode == .insert && editor.insert?.index == 0 && editor.cursor == Point(200, 200))
        #expect(Editor().type("<tab>i").status.hasSuffix("i changes a shape; pick one with j k"))
    }

    @Test func iInNormalModeMakesTheShapesLayerCurrent() {
        let editor = Editor().type("r<esc><tab>a<esc>lllllll").type("i<esc>")
        #expect(editor.currentLayer == 1)
        editor.type("hhhhhhhi")
        #expect(editor.selection == .shape(Place(0, 0)) && editor.insert?.layer == 0)
    }

    @Test func rStartsRenamingAndEnterComesBackToLayersMode() {
        let editor = Editor().type("<tab>R")
        #expect(editor.mode == .command && editor.commandLine == ":name ")
        editor.type("sky high<cr>")
        #expect(editor.mode == .layers && editor.drawing.layers[0].name == "sky high")
        #expect(editor.history.changes.last == .renameLayer(0, name: "sky high"))
        #expect(editor.type("R<esc>").mode == .normal)
    }

    @Test func nameNeedsAName() {
        #expect(Editor().type(":name  <cr>").status.hasSuffix(":name needs a name like :name sky"))
    }

    @Test func undoInLayersModeStaysThereAndKeepsTheSelectionOnTheDrawing() {
        let editor = Editor().type("<tab>aau")
        #expect(editor.mode == .layers && editor.drawing.layers.count == 2 && editor.selection == .layer(1))
        editor.type("uu")
        #expect(editor.selection == .layer(0))
    }

    @Test func theDrawerShowsTheShapeInHand() {
        let editor = Editor().type("r<esc>o")
        #expect(editor.selection == .shape(Place(0, 1)) && editor.rows.count == 3)
        editor.type("x")
        #expect(editor.selection == .shape(Place(0, 0)))
    }
}
