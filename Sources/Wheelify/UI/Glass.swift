import AppKit
import SwiftUI

// MARK: - VisualEffectBackground

public struct VisualEffectBackground: NSViewRepresentable {
    public var material: NSVisualEffectView.Material
    public var blendingMode: NSVisualEffectView.BlendingMode
    public var state: NSVisualEffectView.State
    public var isLight: Bool

    public init(
        material: NSVisualEffectView.Material = .hudWindow,
        blendingMode: NSVisualEffectView.BlendingMode = .behindWindow,
        state: NSVisualEffectView.State = .active,
        isLight: Bool = false
    ) {
        self.material = material
        self.blendingMode = blendingMode
        self.state = state
        self.isLight = isLight
    }

    public func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = state
        view.isEmphasized = true
        view.appearance = NSAppearance(named: isLight ? .vibrantLight : .vibrantDark)
        return view
    }

    public func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
        nsView.state = state
        nsView.appearance = NSAppearance(named: isLight ? .vibrantLight : .vibrantDark)
    }
}

// MARK: - Glass<S: Shape>

public struct Glass<S: Shape>: View {
    public let shape: S
    public var style: RingStyle
    public var tintHue: Double
    public var isInteractive: Bool

    public init(
        _ shape: S,
        style: RingStyle = .liquidGlass,
        tintHue: Double = 0.56,
        isInteractive: Bool = true
    ) {
        self.shape = shape
        self.style = style
        self.tintHue = tintHue
        self.isInteractive = isInteractive
    }

    public var body: some View {
        ZStack {
            VisualEffectBackground(
                material: visualMaterial,
                blendingMode: .behindWindow,
                state: .active,
                isLight: style.isLightTheme
            )
            .clipShape(shape)

            shape.fill(surfaceGradient)

            if style == .liquidGlass || style == .daylightGlass || style == .aurora {
                shape.fill(specularReflectionGradient)
            }

            shape.stroke(borderGradient, lineWidth: borderWidth)
        }
        .shadow(color: shadowColor, radius: 20, x: 0, y: 10)
    }

    private var visualMaterial: NSVisualEffectView.Material {
        switch style {
        case .daylightGlass, .studio, .native:
            return .popover
        case .liquidGlass, .tinted:
            return .hudWindow
        case .aurora, .obsidian:
            return .hudWindow
        }
    }

    private var borderWidth: CGFloat {
        switch style {
        case .liquidGlass: return 1.15
        default: return 1.0
        }
    }

    private var specularReflectionGradient: LinearGradient {
        LinearGradient(
            colors: [
                Color.white.opacity(style.isLightTheme ? 0.55 : 0.08),
                Color.white.opacity(0.02),
                Color.clear
            ],
            startPoint: .topLeading,
            endPoint: .center
        )
    }

    private var surfaceGradient: LinearGradient {
        switch style {
        case .daylightGlass:
            return LinearGradient(
                colors: [
                    Color(red: 0.995, green: 0.995, blue: 0.992).opacity(0.96),
                    Color(red: 0.975, green: 0.975, blue: 0.970).opacity(0.95)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        case .liquidGlass:
            return LinearGradient(
                colors: [
                    Color.white.opacity(0.86),
                    Color(red: 0.96, green: 0.965, blue: 0.975).opacity(0.82)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .studio:
            return LinearGradient(
                colors: [
                    Color(red: 0.969, green: 0.969, blue: 0.961).opacity(0.97),
                    Color(red: 0.949, green: 0.949, blue: 0.941).opacity(0.96)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        case .native:
            return LinearGradient(
                colors: [
                    Color.white.opacity(0.92),
                    Color(white: 0.96).opacity(0.92)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        case .tinted:
            return LinearGradient(
                colors: [
                    Color(hue: tintHue, saturation: 0.10, brightness: 0.99).opacity(0.94),
                    Color(hue: tintHue, saturation: 0.14, brightness: 0.96).opacity(0.92)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .obsidian:
            return LinearGradient(
                colors: [
                    Color(red: 0.10, green: 0.10, blue: 0.11).opacity(0.95),
                    Color(red: 0.06, green: 0.06, blue: 0.07).opacity(0.97)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        case .aurora:
            return LinearGradient(
                colors: [
                    Color(red: 0.13, green: 0.14, blue: 0.17).opacity(0.94),
                    Color(red: 0.09, green: 0.10, blue: 0.12).opacity(0.96)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }

    private var borderGradient: LinearGradient {
        if style.isLightTheme {
            return LinearGradient(
                colors: [
                    Color.black.opacity(0.10),
                    Color.black.opacity(0.08)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        } else {
            return LinearGradient(
                colors: [
                    Color.white.opacity(0.16),
                    Color.white.opacity(0.08)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        }
    }

    private var shadowColor: Color {
        style.isLightTheme ? Color.black.opacity(0.12) : Color.black.opacity(0.38)
    }
}

// MARK: - WheelifyLogoView

public struct WheelifyLogoView: View {
    public var size: CGFloat = 32

    public init(size: CGFloat = 32) {
        self.size = size
    }

    public var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.24, style: .continuous)
                .fill(Color.white)
                .overlay(
                    RoundedRectangle(cornerRadius: size * 0.24, style: .continuous)
                        .strokeBorder(Color.black.opacity(0.12), lineWidth: max(1, size * 0.03))
                )
                .shadow(color: Color.black.opacity(0.06), radius: size * 0.08, y: size * 0.03)

            Annulus(innerRadius: size * 0.15, outerRadius: size * 0.34)
                .fill(Color(red: 0.07, green: 0.07, blue: 0.08))
                .frame(width: size, height: size)

            ForEach(0..<8, id: \.self) { idx in
                Rectangle()
                    .fill(Color.white)
                    .frame(width: max(1.1, size * 0.038), height: size * 0.22)
                    .offset(y: -size * 0.245)
                    .rotationEffect(.degrees(Double(idx) * 45.0))
            }

            Circle()
                .fill(Color(red: 0.07, green: 0.07, blue: 0.08))
                .frame(width: size * 0.13, height: size * 0.13)
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Hairline & Reusable UI Primitives

public struct Hairline: View {
    public init() {}
    public var body: some View {
        Rectangle()
            .fill(Color.primary.opacity(0.08))
            .frame(height: 1)
    }
}

public extension View {
    func glassCard(cornerRadius: CGFloat = 10, fillOpacity: Double = 0.04) -> some View {
        self
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(Color.primary.opacity(min(fillOpacity, 0.045)))
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.085), lineWidth: 1)
            )
    }
}

public struct ShortcutCaps: View {
    public let parts: [String]

    public init(parts: [String]) {
        self.parts = parts
    }

    public var body: some View {
        HStack(spacing: 4) {
            ForEach(Array(parts.enumerated()), id: \.offset) { _, part in
                Text(part)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color.primary.opacity(0.85))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .fill(Color.primary.opacity(0.06))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.11), lineWidth: 0.8)
                    )
            }
        }
    }
}

public struct ChecklistRow: View {
    public let title: String
    public let subtitle: String?
    public let isDone: Bool
    public let accent: Color
    public let onToggle: () -> Void
    public let onDelete: (() -> Void)?

    @State private var isHovered = false

    public init(
        title: String,
        subtitle: String? = nil,
        isDone: Bool,
        accent: Color = Color(red: 0.09, green: 0.52, blue: 0.28),
        onToggle: @escaping () -> Void,
        onDelete: (() -> Void)? = nil
    ) {
        self.title = title
        self.subtitle = subtitle
        self.isDone = isDone
        self.accent = accent
        self.onToggle = onToggle
        self.onDelete = onDelete
    }

    public var body: some View {
        HStack(spacing: 10) {
            Button(action: onToggle) {
                Image(systemName: isDone ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(isDone ? accent : Color.primary.opacity(0.45))
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13, weight: .medium))
                    .strikethrough(isDone, color: Color.primary.opacity(0.45))
                    .foregroundStyle(isDone ? Color.primary.opacity(0.45) : Color.primary)
                    .lineLimit(2)

                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.system(size: 11))
                        .foregroundStyle(Color.primary.opacity(0.60))
                }
            }

            Spacer(minLength: 4)

            if let onDelete, isHovered {
                Button(action: onDelete) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(Color.primary.opacity(0.55))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(isHovered ? Color.primary.opacity(0.065) : Color.primary.opacity(0.035))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .strokeBorder(Color.primary.opacity(isHovered ? 0.14 : 0.08), lineWidth: 1)
        )
        .onHover { isHovered = $0 }
    }
}
