import KdrawKit
import Testing

struct ChangeTests {
    let box = Shape(.rectangle, center: Point(100, 100), width: 40, height: 20)
    let ring = Shape(.oval, center: Point(50, 60), width: 30, height: 30, style: Style(fill: .white))

    @Test func replayingNothingGivesANewDrawing() throws {
        #expect(try Drawing.replaying([]) == Drawing())
    }

    @Test func replayingAppliesEachChangeInOrder() throws {
        let moved = Shape(.rectangle, center: Point(110, 100), width: 40, height: 20)
        let drawing = try Drawing.replaying([
            .add(box), .add(ring), .update(index: 0, shape: moved), .delete(index: 1), .canvas(width: 600, height: 300),
        ])
        #expect(drawing == Drawing(width: 600, height: 300, shapes: [moved]))
    }

    @Test func aChangeToAShapeThatIsntThereCantBeReplayed() {
        #expect(throws: ReplayError(change: 1, problem: "can't be applied to the drawing before it")) {
            try Drawing.replaying([.add(box), .delete(index: 1)])
        }
        #expect(Drawing().applying(.update(index: 0, shape: box)) == nil)
    }

    @Test func aCanvasMustBeMoreThanZeroEachWay() {
        #expect(Drawing().applying(.canvas(width: 0, height: 10)) == nil)
    }
}
