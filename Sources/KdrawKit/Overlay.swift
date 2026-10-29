import CoreGraphics

public enum Overlay {
    static let accent = CGColor(srgbRed: 0.04, green: 0.45, blue: 0.95, alpha: 1)

    public static func draw(_ editor: Editor, theme: Theme, in context: CGContext, unit: Double) {
        let drawing = editor.screenDrawing
        context.setFillColor(Color.white.cgColor)
        context.fill(CGRect(x: 0, y: 0, width: drawing.width, height: drawing.height))
        if editor.showsGrid { grid(drawing, color: theme.gridlines.cgColor, in: context, unit: unit) }
        Renderer.draw(drawing, in: context)
        if let insert = editor.insert { inHand(insert, in: context, unit: unit) }
        cursor(editor.cursor, color: theme.cursor.cgColor, in: context, unit: unit)
    }

    static func grid(_ drawing: Drawing, color: CGColor, in context: CGContext, unit: Double) {
        for (step, line) in [(10.0, color.copy(alpha: color.alpha * 0.4)!), (50.0, color)] {
            context.setStrokeColor(line)
            context.setLineWidth(unit)
            for x in stride(from: step, to: drawing.width, by: step) {
                context.move(to: CGPoint(x: x, y: 0))
                context.addLine(to: CGPoint(x: x, y: drawing.height))
            }
            for y in stride(from: step, to: drawing.height, by: step) {
                context.move(to: CGPoint(x: 0, y: y))
                context.addLine(to: CGPoint(x: drawing.width, y: y))
            }
            context.strokePath()
        }
    }

    static func inHand(_ insert: InsertSession, in context: CGContext, unit: Double) {
        let shape = insert.shape
        context.saveGState()
        context.addPath(Renderer.path(for: shape))
        context.setStrokeColor(accent)
        context.setLineWidth(1.5 * unit)
        context.setLineDash(phase: 0, lengths: [4 * unit, 3 * unit])
        context.strokePath()
        context.restoreGState()
        let points = shape.curve?.points ?? shape.corners.map { CurvePoint($0, corner: true) }
        for (index, point) in points.enumerated() {
            let rect = CGRect(x: point.at.x - 2.5 * unit, y: point.at.y - 2.5 * unit, width: 5 * unit, height: 5 * unit)
            let selected = insert.tool == .points && index == insert.point
            context.setFillColor(selected ? accent : CGColor(gray: 1, alpha: 1))
            context.setStrokeColor(accent)
            context.setLineWidth(unit)
            if point.corner {
                context.fill(rect)
                context.stroke(rect)
            } else {
                context.fillEllipse(in: rect)
                context.strokeEllipse(in: rect)
            }
        }
    }

    static func cursor(_ point: Point, color: CGColor, in context: CGContext, unit: Double) {
        let c = point.cgPoint
        context.setStrokeColor(color)
        context.setLineWidth(1.5 * unit)
        for (dx, dy) in [(1.0, 0.0), (-1, 0), (0, 1), (0, -1)] {
            context.move(to: CGPoint(x: c.x + dx * 4 * unit, y: c.y + dy * 4 * unit))
            context.addLine(to: CGPoint(x: c.x + dx * 10 * unit, y: c.y + dy * 10 * unit))
        }
        context.strokePath()
        context.strokeEllipse(in: CGRect(x: c.x - 2 * unit, y: c.y - 2 * unit, width: 4 * unit, height: 4 * unit))
    }
}
