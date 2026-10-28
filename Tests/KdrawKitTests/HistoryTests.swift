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

    let start = Change.canvas(width: 400, height: 400)

    @Test func aNewDocumentBeginsWithA400By400CanvasThatCantBeUndone() {
        var history = History()
        #expect(history.saved == [start])
        #expect(history.drawing == Drawing(width: 400, height: 400))
        #expect(!history.canUndo)
        #expect(history.undo() == nil)
    }

    @Test func undoWalksBackThroughTheChangeHistory() {
        var history = history(.add(a), .add(b))
        let first = history.undo()
        #expect(first == .add(b))
        #expect(history.drawing.shapes == [a])
        let second = history.undo()
        #expect(second == .add(a))
        #expect(history.drawing == Drawing(width: 400, height: 400))
        let third = history.undo()
        #expect(third == nil)
    }

    @Test func redoMovesForwardAlongTheTimeline() {
        var history = history(.add(a), .add(b))
        history.undo()
        history.undo()
        let first = history.redo()
        #expect(first == .add(a))
        let second = history.redo()
        #expect(second == .add(b))
        #expect(history.drawing.shapes == [a, b])
        let third = history.redo()
        #expect(third == nil)
    }

    @Test func aNewChangeAfterAnUndoStartsANewTimeline() {
        var history = history(.add(a), .add(b))
        history.undo()
        history.record(.add(c))
        #expect(!history.canRedo)
        #expect(history.changes == [start, .add(a), .add(c)])
    }

    @Test func aSavedHistoryEndsAtTheCurrentPoint() throws {
        var history = history(.add(a), .add(b), .add(c))
        history.undo()
        #expect(history.saved == [start, .add(a), .add(b)])
        #expect(try Drawing.replaying(history.saved) == history.drawing)
        #expect(history.canRedo)
    }

    @Test func aChangeThatLeavesTheDrawingAsItWasIsntRecorded() {
        var history = history(.add(a))
        let same = history.record(.update(index: 0, shape: a))
        let missing = history.record(.delete(index: 5))
        #expect(!same && !missing)
        #expect(history.changes == [start, .add(a)])
    }

    @Test func aReadHistoryIsAllInThePast() throws {
        let history = try History(saved: [start, .add(a), .add(b)])
        #expect(history.drawing.shapes == [a, b])
        #expect(history.canUndo && !history.canRedo)
    }

    @Test func aReadHistoryMustBeginWithACanvasChange() {
        for saved in [[], [Change.add(a)]] {
            #expect(throws: ReplayError(change: 0, problem: "must be a canvas change")) {
                try History(saved: saved)
            }
        }
    }
}
