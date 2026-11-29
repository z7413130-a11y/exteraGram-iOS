import CoreGraphics
import QuartzCore
import UIKit

public enum StoryAvatarOutline {
    /// The fraction uses the same convention as AvatarNode. A square has no corner radius.
    public static func path(in bounds: CGRect, cornerFraction: CGFloat) -> CGPath {
        let result = CGMutablePath()
        guard bounds.width > 0, bounds.height > 0 else { return result }
        let r = min(bounds.width, bounds.height) * min(0.5, max(0, cornerFraction))
        // Start at twelve o'clock, where the regular story ring starts.
        result.move(to: CGPoint(x: bounds.midX, y: bounds.minY))
        let corners: [(CGPoint, CGFloat)] = [
            (CGPoint(x: bounds.maxX - r, y: bounds.minY + r), -.pi / 2),
            (CGPoint(x: bounds.maxX - r, y: bounds.maxY - r), 0),
            (CGPoint(x: bounds.minX + r, y: bounds.maxY - r), .pi / 2),
            (CGPoint(x: bounds.minX + r, y: bounds.minY + r), .pi),
        ]
        for (corner, start) in corners {
            if r > 0 {
                result.addArc(center: corner, radius: r, startAngle: start, endAngle: start + .pi / 2, clockwise: false)
            } else {
                result.addLine(to: corner)
            }
        }
        result.closeSubpath()
        return result
    }

    public static func perimeter(in bounds: CGRect, cornerFraction: CGFloat) -> CGFloat {
        let radius = min(bounds.width, bounds.height) * min(0.5, max(0, cornerFraction))
        return max(0, 2 * (bounds.width + bounds.height) + (2 * .pi - 8) * radius)
    }

    /// Uses equal gaps along the actual contour instead of projecting circular angles onto a square.
    public static func segments(in bounds: CGRect, cornerFraction: CGFloat, count: Int, range: Range<Int>, gap: CGFloat, rotation: CGFloat = 0) -> CGPath {
        let result = CGMutablePath()
        let outline = self.path(in: bounds, cornerFraction: cornerFraction)
        let perimeter = self.perimeter(in: bounds, cornerFraction: cornerFraction)
        guard !range.isEmpty, count > 0, perimeter > 0 else { return result }
        guard count > 1 else { return outline }
        let span = perimeter / CGFloat(count)
        let gap = min(max(0, gap), span * 0.6)
        let length = span - gap
        for index in range {
            let offset = (span * CGFloat(index) + gap * 0.5 + rotation * perimeter).truncatingRemainder(dividingBy: perimeter)
            let start = offset < 0 ? offset + perimeter : offset
            result.addPath(outline.copy(dashingWithPhase: -start, lengths: [length, perimeter]))
            if start + length > perimeter {
                result.addPath(outline.copy(dashingWithPhase: 0, lengths: [start + length - perimeter, perimeter]))
            }
        }
        return result
    }
    public static func updateProgress(layer: CAShapeLayer, perimeter: CGFloat, progress: CGFloat?) {
        layer.removeAnimation(forKey: "rotation")
        if let progress {
            layer.removeAnimation(forKey: "outlineLoading")
            layer.lineDashPattern = nil
            layer.strokeEnd = max(0, min(1, progress))
        } else {
            layer.strokeEnd = 1
            let dash = max(1, perimeter * 0.08)
            let period = max(2, perimeter * 0.25)
            layer.lineDashPattern = [NSNumber(value: Double(dash)), NSNumber(value: Double(period - dash))]
            if !UIAccessibility.isReduceMotionEnabled {
                let animation = CABasicAnimation(keyPath: "lineDashPhase")
                animation.fromValue = 0
                animation.toValue = NSNumber(value: Double(period))
                animation.duration = 1
                animation.repeatCount = .infinity
                animation.timingFunction = CAMediaTimingFunction(name: .linear)
                layer.add(animation, forKey: "outlineLoading")
            }
        }
    }

}
