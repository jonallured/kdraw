import KdrawKit
import Testing

struct HistoryTests {
    let a = Shape(.rectangle, center: Point(10, 10), width: 4, height: 4)
    let b = Shape(.oval, center: Point(20, 20), width: 6, height: 6)
    let c = Shape(.line, center: Point(30, 30), width: 8)

    func history(_ changes: Change...) -> History {
        var history = History()
        for change in changes { history.record(change) }
        return history
    }

    let start = History.start()

    @Test func aNewDocumentBeginsWithA400By400CanvasAndALayerThatCantBeUndone() {
        var history = History()
        #expect(history.saved == [.canvas(width: 400, height: 400), .addLayer(at: 0, name: "Layer 1")])
        #expect(history.drawing == Drawing(width: 400, height: 400, layers: [Layer("Layer 1")]))
        #expect(!history.canUndo)
        #expect(history.undo() == nil)
    }

    @Test func undoWalksBackThroughTheChangeHistory() {
        var history = history(.add(a, layer: 0), .add(b, layer: 0))
        let first = history.undo()
        #expect(first == .add(b, layer: 0))
        #expect(history.drawing.visibleShapes == [a])
        let second = history.undo()
        #expect(second == .add(a, layer: 0))
        #expect(history.drawing == History().drawing)
        let third = history.undo()
        #expect(third == nil)
    }

    @Test func redoMovesForwardAlongTheTimeline() {
        var history = history(.add(a, layer: 0), .add(b, layer: 0))
        history.undo()
        history.undo()
        let first = history.redo()
        #expect(first == .add(a, layer: 0))
        let second = history.redo()
        #expect(second == .add(b, layer: 0))
        #expect(history.drawing.visibleShapes == [a, b])
        let third = history.redo()
        #expect(third == nil)
    }

    @Test func aNewChangeAfterAnUndoStartsANewTimeline() {
        var history = history(.add(a, layer: 0), .add(b, layer: 0))
        history.undo()
        history.record(.add(c, layer: 0))
        #expect(!history.canRedo)
        #expect(history.changes == start + [.add(a, layer: 0), .add(c, layer: 0)])
    }

    @Test func aSavedHistoryEndsAtTheCurrentPoint() throws {
        var history = history(.add(a, layer: 0), .add(b, layer: 0), .add(c, layer: 0))
        history.undo()
        #expect(history.saved == start + [.add(a, layer: 0), .add(b, layer: 0)])
        #expect(try Drawing.replaying(history.saved) == history.drawing)
        #expect(history.canRedo)
    }

    @Test func aChangeThatLeavesTheDrawingAsItWasIsntRecorded() {
        var history = history(.add(a, layer: 0))
        let same = history.record(.update(Place(0, 0), shape: a))
        let missing = history.record(.delete(Place(0, 5)))
        #expect(!same && !missing)
        #expect(history.changes == start + [.add(a, layer: 0)])
    }

    @Test func aReadHistoryIsAllInThePast() throws {
        let history = try History(saved: start + [.add(a, layer: 0), .add(b, layer: 0)])
        #expect(history.drawing.visibleShapes == [a, b])
        #expect(history.canUndo && !history.canRedo)
    }

    @Test func aReadHistoryMustBeginWithACanvasChange() {
        for saved in [[], [Change.add(a, layer: 0)]] {
            #expect(throws: ReplayError(change: 0, problem: "must be a canvas change")) {
                try History(saved: saved)
            }
        }
    }

    @Test func aReadHistoryMustThenAddTheFirstLayer() {
        let canvas = Change.canvas(width: 400, height: 400)
        for saved in [[canvas], [canvas, .add(a, layer: 0)], [canvas, .addLayer(at: 1, name: "Layer 1")]] {
            #expect(throws: ReplayError(change: 1, problem: "must add the first layer")) {
                try History(saved: saved)
            }
        }
    }
}
