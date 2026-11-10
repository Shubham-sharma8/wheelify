import CoreGraphics
import SwiftUI

// MARK: - Annulus

public struct Annulus: Shape {
    public var innerRadius: CGFloat
    public var outerRadius: CGFloat

    public init(innerRadius: CGFloat, outerRadius: CGFloat) {
        self.innerRadius = innerRadius
        self.outerRadius = outerRadius
    }

    public func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let steps = 240
        var path = Path()

        // Outer circle subpath (counter-clockwise in polar)
        path.move(to: CGPoint(x: center.x + outerRadius, y: center.y))
        for i in 1...steps {
            let theta = Double(i) * (2.0 * .pi / Double(steps))
            path.addLine(to: CGPoint(
                x: center.x + CGFloat(cos(theta)) * outerRadius,
                y: center.y - CGFloat(sin(theta)) * outerRadius
            ))
        }
        path.closeSubpath()

        // Inner circle subpath (opposite winding direction so winding fill leaves center hollow, and stroke has no radial seam)
        path.move(to: CGPoint(x: center.x + innerRadius, y: center.y))
        for i in 1...steps {
            let theta = -Double(i) * (2.0 * .pi / Double(steps))
            path.addLine(to: CGPoint(
                x: center.x + CGFloat(cos(theta)) * innerRadius,
                y: center.y - CGFloat(sin(theta)) * innerRadius
            ))
        }
        path.closeSubpath()

        return path
    }
}

// MARK: - RoundedSector (Minkowski-Dilated Rounded Annular Sector)

public struct RoundedSector: Shape {
    public var innerRadius: CGFloat
    public var outerRadius: CGFloat
    public var startAngle: Double // Standard polar angle (+pi/2 = top)
    public var endAngle: Double   // Standard polar angle (clockwise < startAngle)
    public var cornerRadius: CGFloat

    public var animatableData: AnimatablePair<Double, Double> {
        get { AnimatablePair(startAngle, endAngle) }
        set {
            startAngle = newValue.first
            endAngle = newValue.second
        }
    }

    public init(
        innerRadius: CGFloat,
        outerRadius: CGFloat,
        startAngle: Double,
        endAngle: Double,
        cornerRadius: CGFloat = 10
    ) {
        self.innerRadius = innerRadius
        self.outerRadius = outerRadius
        self.startAngle = startAngle
        self.endAngle = endAngle
        self.cornerRadius = cornerRadius
    }

    public func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let span = abs(startAngle - endAngle)
        guard span > 0.001, outerRadius > innerRadius else { return Path() }

        let radialThickness = outerRadius - innerRadius
        let r = min(max(cornerRadius, 0), radialThickness * 0.42)
        let rIn = innerRadius + r
        let rOut = outerRadius - r
        guard rOut > rIn else { return Path() }

        let angularInset = Double(r / max(rIn, 1))
        let hiAngle = max(startAngle, endAngle) - angularInset
        let loAngle = min(startAngle, endAngle) + angularInset
        guard hiAngle > loAngle else { return Path() }

        let arcStep = 0.013 // ~0.75 degree per vertex
        let steps = max(2, Int(ceil(abs(hiAngle - loAngle) / arcStep)))

        var corePath = Path()
        for i in 0...steps {
            let t = Double(i) / Double(steps)
            let theta = loAngle + (hiAngle - loAngle) * t
            let pt = CGPoint(
                x: center.x + CGFloat(cos(theta)) * rOut,
                y: center.y - CGFloat(sin(theta)) * rOut
            )
            if i == 0 {
                corePath.move(to: pt)
            } else {
                corePath.addLine(to: pt)
            }
        }
        for i in 0...steps {
            let t = Double(i) / Double(steps)
            let theta = hiAngle - (hiAngle - loAngle) * t
            let pt = CGPoint(
                x: center.x + CGFloat(cos(theta)) * rIn,
                y: center.y - CGFloat(sin(theta)) * rIn
            )
            corePath.addLine(to: pt)
        }
        corePath.closeSubpath()

        guard r > 0 else { return corePath }
        let cgCore = corePath.cgPath
        let stroked = cgCore.copy(
            strokingWithWidth: r * 2.0,
            lineCap: .round,
            lineJoin: .round,
            miterLimit: 10.0
        )
        let unified = stroked.union(cgCore, using: .winding)
        return Path(unified)
    }
}

// MARK: - RadialLines

public struct RadialLines: Shape {
    public var innerRadius: CGFloat
    public var outerRadius: CGFloat
    public var angles: [Double] // Standard polar angles

    public init(innerRadius: CGFloat, outerRadius: CGFloat, angles: [Double]) {
        self.innerRadius = innerRadius
        self.outerRadius = outerRadius
        self.angles = angles
    }

    public func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        var path = Path()
        for angle in angles {
            let p1 = CGPoint(
                x: center.x + CGFloat(cos(angle)) * innerRadius,
                y: center.y - CGFloat(sin(angle)) * innerRadius
            )
            let p2 = CGPoint(
                x: center.x + CGFloat(cos(angle)) * outerRadius,
                y: center.y - CGFloat(sin(angle)) * outerRadius
            )
            path.move(to: p1)
            path.addLine(to: p2)
        }
        return path
    }
}

// MARK: - ArcLine

public struct ArcLine: Shape {
    public var radius: CGFloat
    public var startAngle: Double // Standard polar angle
    public var endAngle: Double   // Standard polar angle

    public var animatableData: AnimatablePair<Double, Double> {
        get { AnimatablePair(startAngle, endAngle) }
        set {
            startAngle = newValue.first
            endAngle = newValue.second
        }
    }

    public init(radius: CGFloat, startAngle: Double, endAngle: Double) {
        self.radius = radius
        self.startAngle = startAngle
        self.endAngle = endAngle
    }

    public func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let span = endAngle - startAngle
        guard abs(span) > 0.0005 else { return Path() }

        let steps = max(2, Int(ceil(abs(span) / 0.013)))
        var path = Path()
        for i in 0...steps {
            let t = Double(i) / Double(steps)
            let theta = startAngle + span * t
            let pt = CGPoint(
                x: center.x + CGFloat(cos(theta)) * radius,
                y: center.y - CGFloat(sin(theta)) * radius
            )
            if i == 0 {
                path.move(to: pt)
            } else {
                path.addLine(to: pt)
            }
        }
        return path
    }
}

// MARK: - HubPiece

public struct HubPiece: Shape {
    public enum Part: Equatable, Sendable {
        case top
        case bottom
        case bottomLeading
        case bottomTrailing
    }

    public var part: Part
    public var radius: CGFloat

    public init(part: Part, radius: CGFloat = RingGeometry.hubRadius) {
        self.part = part
        self.radius = radius
    }

    public func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let circleRect = CGRect(
            x: center.x - radius,
            y: center.y - radius,
            width: radius * 2,
            height: radius * 2
        )
        let circlePath = CGPath(ellipseIn: circleRect, transform: nil)

        let clipRect: CGRect = {
            switch part {
            case .top:
                return CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 0.44)
            case .bottom:
                return CGRect(x: center.x - radius, y: center.y + radius * 0.56, width: radius * 2, height: radius * 0.44)
            case .bottomLeading:
                return CGRect(x: center.x - radius, y: center.y + radius * 0.35, width: radius * 0.98, height: radius * 0.65)
            case .bottomTrailing:
                return CGRect(x: center.x + radius * 0.02, y: center.y + radius * 0.35, width: radius * 0.98, height: radius * 0.65)
            }
        }()
        let rectPath = CGPath(rect: clipRect, transform: nil)
        let intersected = circlePath.intersection(rectPath, using: .winding)
        return Path(intersected)
    }
}

// MARK: - GaugeTicksShape (Wheelify Precision Telemetry Rim)

public struct GaugeTicksShape: Shape {
    public var radius: CGFloat
    public var tickCount: Int

    public init(radius: CGFloat = 151.0, tickCount: Int = 48) {
        self.radius = radius
        self.tickCount = tickCount
    }

    public func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        var path = Path()
        for i in 0..<tickCount {
            let angle = Double(i) * (2.0 * .pi / Double(tickCount))
            let isMajor = (i % 6 == 0)
            let inner = radius - (isMajor ? 4.5 : 2.2)
            let outer = radius
            let p1 = CGPoint(
                x: center.x + CGFloat(cos(angle)) * inner,
                y: center.y - CGFloat(sin(angle)) * inner
            )
            let p2 = CGPoint(
                x: center.x + CGFloat(cos(angle)) * outer,
                y: center.y - CGFloat(sin(angle)) * outer
            )
            path.move(to: p1)
            path.addLine(to: p2)
        }
        return path
    }
}
