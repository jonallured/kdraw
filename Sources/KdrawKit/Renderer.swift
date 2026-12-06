import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

public enum Renderer {
    public static func draw(_ drawing: Drawing, in context: CGContext) {
        for shape in drawing.visibleShapes { draw(shape, in: context) }
    }

    public static func draw(_ shape: Shape, in context: CGContext) {
        let path = self.path(for: shape)
        if let fill = shape.style.fill, shape.canFill {
            context.addPath(path)
            context.setFillColor(fill.cgColor)
            context.fillPath()
        }
        if let stroke = shape.style.stroke, shape.style.strokeWidth > 0 {
            context.addPath(path)
            context.setStrokeColor(stroke.cgColor)
            context.setLineWidth(shape.style.strokeWidth)
            context.setLineCap(.round)
            context.strokePath()
        }
    }

    public static func path(for shape: Shape) -> CGPath {
        let path = CGMutablePath()
        switch shape.kind {
        case .line:
            let (from, to) = shape.ends
            path.move(to: from.cgPoint)
            path.addLine(to: to.cgPoint)
        case .rectangle, .oval:
            let rect = CGRect(x: -shape.width / 2, y: -shape.height / 2, width: shape.width, height: shape.height)
            let transform = CGAffineTransform(translationX: shape.center.x, y: shape.center.y)
                .rotated(by: shape.rotation * .pi / 180)
            let radius = min(shape.radius, shape.largestRadius)
            if shape.kind == .oval {
                path.addEllipse(in: rect, transform: transform)
            } else if radius > 0 {
                path.addRoundedRect(in: rect, cornerWidth: radius, cornerHeight: radius, transform: transform)
            } else {
                path.addRect(rect, transform: transform)
            }
        case .curve:
            guard let curve = shape.curve, let first = curve.segments.first else { break }
            path.move(to: first.from.cgPoint)
            for segment in curve.segments {
                if segment.straight {
                    path.addLine(to: segment.to.cgPoint)
                } else {
                    path.addCurve(to: segment.to.cgPoint, control1: segment.c1.cgPoint, control2: segment.c2.cgPoint)
                }
            }
            if curve.closed { path.closeSubpath() }
        }
        return path
    }

    public static func context(width: Double, height: Double, scale: Double) -> CGContext {
        let context = CGContext(data: nil, width: Int((width * scale).rounded()), height: Int((height * scale).rounded()),
                                bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.translateBy(x: 0, y: height * scale)
        context.scaleBy(x: scale, y: -scale)
        return context
    }

    public static func image(of drawing: Drawing, scale: Double = 2) -> CGImage {
        let context = context(width: drawing.width, height: drawing.height, scale: scale)
        context.setFillColor(Color.white.cgColor)
        context.fill(CGRect(x: 0, y: 0, width: drawing.width, height: drawing.height))
        draw(drawing, in: context)
        return context.makeImage()!
    }

    public static func png(_ image: CGImage) -> Data {
        let data = NSMutableData()
        let destination = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil)!
        CGImageDestinationAddImage(destination, image, nil)
        CGImageDestinationFinalize(destination)
        return data as Data
    }
}

public enum ExportFormat: String, CaseIterable, Sendable {
    case png = "PNG"

    public func data(for drawing: Drawing) -> Data {
        switch self {
        case .png: Renderer.png(Renderer.image(of: drawing))
        }
    }
}

extension Color {
    public var cgColor: CGColor {
        CGColor(srgbRed: Double(red) / 255, green: Double(green) / 255, blue: Double(blue) / 255, alpha: Double(alpha) / 255)
    }
}

extension Point {
    public var cgPoint: CGPoint { CGPoint(x: x, y: y) }
}
