import KdrawKit
import Testing

struct ChangeTests {
    let box = Shape(.rectangle, center: Point(100, 100), width: 40, height: 20)
    let ring = Shape(.oval, center: Point(50, 60), width: 30, height: 30, style: Style(fill: .white))

    @Test func replayingNothingGivesANewDrawing() throws {
        #expect(try Drawing.replaying([]) == Drawing())
        #expect(Drawing().layers.isEmpty)
    }

    @Test func replayingAppliesEachChangeInOrder() throws {
        let moved = Shape(.rectangle, center: Point(110, 100), width: 40, height: 20)
        let drawing = try Drawing.replaying([
            .addLayer(at: 0, name: "Layer 1"), .add(box, layer: 0), .add(ring, layer: 0), .update(Place(0, 0), shape: moved), .delete(Place(0, 1)),
            .canvas(width: 600, height: 300),
        ])
        #expect(drawing == Drawing(width: 600, height: 300, shapes: [moved]))
    }

    @Test func aChangeToAShapeThatIsntThereCantBeReplayed() {
        #expect(throws: ReplayError(change: 0, problem: "can't be applied to the drawing before it")) {
            try Drawing.replaying([.add(box, layer: 0)])
        }
        #expect(Drawing().applying(.update(Place(0, 0), shape: box)) == nil)
        #expect(Drawing().applying(.add(box, layer: 1)) == nil)
    }

    @Test func aCanvasMustBeMoreThanZeroEachWay() {
        #expect(Drawing().applying(.canvas(width: 0, height: 10)) == nil)
    }
}
