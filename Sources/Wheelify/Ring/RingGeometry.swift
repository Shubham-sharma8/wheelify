import CoreGraphics
import Foundation

public enum RingGeometry {
    public static let canvasSize: CGFloat = 468.0
    public static let hubRadius: CGFloat = 55.0
    public static let ringInnerRadius: CGFloat = 61.0
    public static let ringOuterRadius: CGFloat = 148.0
    public static let ringIconRadius: CGFloat = 104.5
    public static let ringNumberRadius: CGFloat = 80.0
    public static let childInnerRadius: CGFloat = 154.0
    public static let childOuterRadius: CGFloat = 202.0
    public static let childIconRadius: CGFloat = 177.0

    public struct ChildLayout: Equatable {
        public let centers: [Double]
        public let spans: [Double]
        public let bandStart: Double
        public let bandEnd: Double

        public init(centers: [Double], spans: [Double], bandStart: Double, bandEnd: Double) {
            self.centers = centers
            self.spans = spans
            self.bandStart = bandStart
            self.bandEnd = bandEnd
        }
    }

    /// Angle of slice `index` out of `count` in standard polar coordinates (`+pi/2` = 12 o'clock top, moving clockwise).
    public static func sliceAngle(index: Int, count: Int) -> Double {
        let safeCount = max(count, 1)
        let step = (2.0 * .pi) / Double(safeCount)
        return (.pi / 2.0) - step * Double(index)
    }

    /// Finds the nearest parent slice index for a polar angle `theta` (`atan2(dy, dx)` where `+y` is up).
    public static func nearestIndex(theta: Double, count: Int) -> Int {
        guard count > 0 else { return 0 }
        let step = (2.0 * .pi) / Double(count)
        var clockwiseFromTop = (.pi / 2.0) - theta
        clockwiseFromTop = clockwiseFromTop.truncatingRemainder(dividingBy: 2.0 * .pi)
        if clockwiseFromTop < 0 {
            clockwiseFromTop += 2.0 * .pi
        }
        let rawIndex = Int((clockwiseFromTop / step).rounded()) % count
        return (rawIndex + count) % count
    }

    /// Computes the outer child fan-out layout centered around `parent` polar angle.
    public static func childLayout(parent: Double, children: [RingItem]) -> ChildLayout {
        guard !children.isEmpty else {
            return ChildLayout(centers: [], spans: [], bandStart: parent, bandEnd: parent)
        }

        let defaultSliceSpan: Double = 0.34 // ~19.5 degrees per regular child button
        var spans: [Double] = []
        spans.reserveCapacity(children.count)

        for child in children {
            if let slider = child.slider {
                spans.append(max(slider.span, 0.52))
            } else {
                spans.append(defaultSliceSpan)
            }
        }

        let totalSpan = spans.reduce(0, +)
        // Band grows clockwise from `bandStart` (`parent + totalSpan / 2`) to `bandEnd` (`parent - totalSpan / 2`)
        let bandStart = parent + totalSpan * 0.5
        let bandEnd = parent - totalSpan * 0.5

        var centers: [Double] = []
        centers.reserveCapacity(children.count)
        var cursor = bandStart
        for span in spans {
            let center = cursor - span * 0.5
            centers.append(center)
            cursor -= span
        }

        return ChildLayout(centers: centers, spans: spans, bandStart: bandStart, bandEnd: bandEnd)
    }

    /// Returns the index of the child slice in `layout` containing or closest to `theta`, or `nil` if cursor moved too far outside the band.
    public static func nearestChild(theta: Double, in layout: ChildLayout) -> Int? {
        guard !layout.centers.isEmpty else { return nil }
        let midAngle = (layout.bandStart + layout.bandEnd) * 0.5
        let halfBand = abs(layout.bandStart - layout.bandEnd) * 0.5
        let tolerance = 0.28 // ~16 degrees forgiveness margin outside band edges

        let diffFromMid = abs(shortestAngularDelta(from: midAngle, to: theta))
        guard diffFromMid <= halfBand + tolerance else {
            return nil
        }

        var bestIndex = 0
        var bestDist = Double.greatestFiniteMagnitude
        for (idx, center) in layout.centers.enumerated() {
            let dist = abs(shortestAngularDelta(from: center, to: theta))
            let normalizedDist = dist / max(layout.spans[idx] * 0.5, 0.01)
            if normalizedDist < bestDist {
                bestDist = normalizedDist
                bestIndex = idx
            }
        }
        return bestIndex
    }

    /// Shortest signed angular difference `target - source` wrapped into `[-pi, pi]`.
    public static func shortestAngularDelta(from source: Double, to target: Double) -> Double {
        var delta = (target - source).truncatingRemainder(dividingBy: 2.0 * .pi)
        if delta > .pi {
            delta -= 2.0 * .pi
        } else if delta < -.pi {
            delta += 2.0 * .pi
        }
        return delta
    }

    /// Converts standard math polar angle (`+pi/2` = top, counter-clockwise positive) to SwiftUI Angle (`0` = right, clockwise positive).
    public static func swiftUIAngle(fromPolar polar: Double) -> Double {
        -polar
    }
}
