import CoreGraphics
import CoreText
import Foundation

public enum Rulers {
    public static let thickness = 20.0
    public static let margin = 20.0
    static let clearance = 24.0
    static let majorSteps = [50.0, 100, 250, 500, 1000, 2500, 5000, 10000]
    static let fill = CGColor(gray: 0.97, alpha: 1)
    static let edge = CGColor(gray: 0.78, alpha: 1)
    static let ticks = CGColor(gray: 0.55, alpha: 1)
    static let labels = CGColor(gray: 0.35, alpha: 1)
    static var font: CTFont { CTFontCreateUIFontForLanguage(.system, 9, nil)! }

    public struct Mark: Equatable, Sendable {
        public var value: Double
        public var major: Bool

        public init(_ value: Double, major: Bool) {
            self.value = value
            self.major = major
        }
    }

    public static func frame(of drawing: Drawing, in bounds: CGRect, rulers: Bool) -> CGRect {
        let inset = rulers ? thickness : 0
        let area = CGRect(x: bounds.minX + inset, y: bounds.minY + inset, width: bounds.width - inset, height: bounds.height - inset)
        let scale = max(0.01, min((area.width - 2 * margin) / drawing.width, (area.height - 2 * margin) / drawing.height))
        let size = CGSize(width: drawing.width * scale, height: drawing.height * scale)
        return CGRect(x: area.midX - size.width / 2, y: area.midY - size.height / 2, width: size.width, height: size.height)
    }

    public static func marks(along length: Double, scale: Double) -> [Mark] {
        let major = majorSteps.first { $0 * scale >= 36 } ?? majorSteps.last!
        let minor = major / 5
        let step = minor * scale >= 4 ? minor : major
        return stride(from: 0, through: length, by: step).map { value in
            Mark(value, major: value.truncatingRemainder(dividingBy: major) == 0)
        }
    }

    public static func draw(cursor: Point, of drawing: Drawing, at frame: CGRect, in bounds: CGRect, theme: Theme,
                            in context: CGContext) {
        let scale = frame.width / drawing.width
        let top = CGRect(x: bounds.minX, y: bounds.minY, width: bounds.width, height: thickness)
        let left = CGRect(x: bounds.minX, y: bounds.minY, width: thickness, height: bounds.height)
        context.saveGState()
        context.setFillColor(fill)
        context.fill([top, left])
        context.setStrokeColor(edge)
        context.setLineWidth(1)
        context.strokeLineSegments(between: [CGPoint(x: top.minX, y: top.maxY - 0.5), CGPoint(x: top.maxX, y: top.maxY - 0.5),
                                             CGPoint(x: left.maxX - 0.5, y: left.minY), CGPoint(x: left.maxX - 0.5, y: left.maxY)])

        let at = CGPoint(x: frame.minX + cursor.x * scale, y: frame.minY + cursor.y * scale)
        context.setStrokeColor(ticks)
        for mark in marks(along: drawing.width, scale: scale) {
            let x = (frame.minX + mark.value * scale).rounded() + 0.5
            context.strokeLineSegments(between: [CGPoint(x: x, y: top.maxY - (mark.major ? 6 : 3)), CGPoint(x: x, y: top.maxY)])
            if mark.major, abs(x - at.x) > clearance {
                label(Editor.number(mark.value), at: CGPoint(x: x, y: top.midY - 3), upright: true, in: context)
            }
        }
        for mark in marks(along: drawing.height, scale: scale) {
            let y = (frame.minY + mark.value * scale).rounded() + 0.5
            context.strokeLineSegments(between: [CGPoint(x: left.maxX - (mark.major ? 6 : 3), y: y), CGPoint(x: left.maxX, y: y)])
            if mark.major, abs(y - at.y) > clearance {
                label(Editor.number(mark.value), at: CGPoint(x: left.midX - 3, y: y), upright: false, in: context)
            }
        }

        context.setFillColor(theme.cursor.cgColor)
        context.fill([CGRect(x: at.x.rounded() - 1, y: top.maxY - 6, width: 2, height: 6),
                      CGRect(x: left.maxX - 6, y: at.y.rounded() - 1, width: 6, height: 2)])
        label(Editor.number(cursor.x), at: CGPoint(x: at.x, y: top.midY - 3), upright: true, marker: theme.cursor, in: context)
        label(Editor.number(cursor.y), at: CGPoint(x: left.midX - 3, y: at.y), upright: false, marker: theme.cursor, in: context)

        context.setFillColor(fill)
        context.fill(CGRect(x: bounds.minX, y: bounds.minY, width: thickness, height: thickness))
        context.restoreGState()
    }

    static func label(_ text: String, at center: CGPoint, upright: Bool, marker: Color? = nil, in context: CGContext) {
        let color = marker == nil ? labels : CGColor(gray: 1, alpha: 1)
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: [
            NSAttributedString.Key(kCTFontAttributeName as String): font,
            NSAttributedString.Key(kCTForegroundColorAttributeName as String): color,
        ]))
        var ascent: CGFloat = 0, descent: CGFloat = 0
        let width = CTLineGetTypographicBounds(line, &ascent, &descent, nil)
        context.saveGState()
        context.translateBy(x: center.x, y: center.y)
        if !upright { context.rotate(by: -.pi / 2) }
        if let marker {
            context.setFillColor(marker.cgColor)
            let pill = CGRect(x: -width / 2 - 3, y: -6.5, width: width + 6, height: 13)
            context.addPath(CGPath(roundedRect: pill, cornerWidth: 3, cornerHeight: 3, transform: nil))
            context.fillPath()
        }
        context.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
        context.textPosition = CGPoint(x: -width / 2, y: (ascent - descent) / 2)
        CTLineDraw(line, context)
        context.restoreGState()
    }
}
