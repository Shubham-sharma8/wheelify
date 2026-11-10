import AppKit
import SwiftUI

// MARK: - RingView

public struct RingView: View {
    @ObservedObject public var model: RingModel
    @ObservedObject public var settings: AppSettings

    public init(model: RingModel, settings: AppSettings) {
        self.model = model
        self.settings = settings
    }

    public var body: some View {
        ZStack {
            ringBase

            if settings.showsTelemetryTicks {
                GaugeTicksShape(radius: RingGeometry.ringOuterRadius + 3.5, tickCount: 48)
                    .stroke(
                        telemetryTickStyle,
                        style: StrokeStyle(lineWidth: 1.2, lineCap: .round)
                    )
                    .frame(width: RingGeometry.canvasSize, height: RingGeometry.canvasSize)
            }

            ForEach(0..<model.pages.count, id: \.self) { pageIdx in
                RingPage(
                    model: model,
                    items: model.pages[pageIdx],
                    isActivePage: pageIdx == model.page,
                    showsNumbers: model.showsNumbers,
                    style: settings.ringStyle,
                    tintHue: settings.ringTintHue
                )
                .rotationEffect(.radians((Double(pageIdx) - model.dialProgress) * 0.35))
                .opacity(pageIdx == model.page ? 1.0 : 0.0)
            }

            if let expanded = model.expandedIndex,
               expanded < model.items.count,
               !model.items[expanded].children.isEmpty {
                ChildBand(
                    model: model,
                    parentIndex: expanded,
                    parentItem: model.items[expanded],
                    children: model.items[expanded].children,
                    layout: model.childLayout(of: expanded),
                    selectedChild: model.selectedChild,
                    style: settings.ringStyle,
                    tintHue: settings.ringTintHue
                )
                .id("childBand-\(model.page)-\(expanded)")
                .transition(.scale(scale: 0.92).combined(with: .opacity))
            }

            Hub(
                model: model,
                style: settings.ringStyle,
                tintHue: settings.ringTintHue
            )

            if !model.searchQuery.isEmpty {
                InlineCommandPill(
                    query: model.searchQuery,
                    result: model.inlineResult
                )
                .offset(y: -RingGeometry.ringOuterRadius - 36)
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .frame(width: RingGeometry.canvasSize, height: RingGeometry.canvasSize)
        .environment(\.colorScheme, settings.ringStyle.colorScheme)
        .scaleEffect(model.scale)
        .modifier(Emergence(isShown: model.isShown))
    }

    private var ringBase: some View {
        Glass(
            Annulus(
                innerRadius: RingGeometry.ringInnerRadius,
                outerRadius: RingGeometry.ringOuterRadius
            ),
            style: settings.ringStyle,
            tintHue: settings.ringTintHue
        )
    }

    private var telemetryTickStyle: AnyShapeStyle {
        AnyShapeStyle(Color.primary.opacity(0.16))
    }
}

// MARK: - Emergence Modifier

struct Emergence: ViewModifier {
    let isShown: Bool

    func body(content: Content) -> some View {
        content
            .scaleEffect(isShown ? 1.0 : 0.72)
            .opacity(isShown ? 1.0 : 0.0)
            .animation(.spring(response: 0.22, dampingFraction: 0.76), value: isShown)
    }
}

// MARK: - RingPage

struct RingPage: View {
    @ObservedObject var model: RingModel
    let items: [RingItem]
    let isActivePage: Bool
    let showsNumbers: Bool
    let style: RingStyle
    let tintHue: Double

    var body: some View {
        let count = max(items.count, 1)
        let sliceSpan = (2.0 * .pi) / Double(count)

        ZStack {
            if items.count > 1 {
                RadialLines(
                    innerRadius: RingGeometry.ringInnerRadius + 6,
                    outerRadius: RingGeometry.ringOuterRadius - 6,
                    angles: (0..<items.count).map { idx in
                        RingGeometry.sliceAngle(index: idx, count: count) + sliceSpan * 0.5
                    }
                )
                .stroke(Color.primary.opacity(0.07), lineWidth: 1)
            }

            if isActivePage, let selectedIndex = model.selectedIndex, selectedIndex < items.count {
                let halfSpan = max(sliceSpan * 0.5 - 0.03, 0.08)
                SliceHighlight(
                    innerRadius: RingGeometry.ringInnerRadius + 3,
                    outerRadius: RingGeometry.ringOuterRadius - 3,
                    startAngle: model.highlightAngle + halfSpan,
                    endAngle: model.highlightAngle - halfSpan,
                    accentColor: items[selectedIndex].accentColor,
                    isPressing: model.isPressing && model.selectedChild == nil
                )
                .transition(.opacity)
            }

            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                let angle = RingGeometry.sliceAngle(index: index, count: count)
                let isSelected = isActivePage && model.selectedIndex == index
                let isExpanded = isActivePage && model.expandedIndex == index

                ZStack {
                    RingIconView(
                        icon: item.icon,
                        size: 24,
                        accentColor: item.accentColor,
                        isSelected: isSelected
                    )
                    .scaleEffect(isSelected ? 1.14 : (isExpanded ? 1.05 : 1.0))
                    .offset(
                        x: CGFloat(cos(angle)) * RingGeometry.ringIconRadius,
                        y: CGFloat(-sin(angle)) * RingGeometry.ringIconRadius
                    )

                    if !item.children.isEmpty {
                        Circle()
                            .fill(Color.primary.opacity(isSelected ? 0.78 : 0.25))
                            .frame(width: 4, height: 4)
                            .offset(
                                x: CGFloat(cos(angle)) * (RingGeometry.ringOuterRadius - 10),
                                y: CGFloat(-sin(angle)) * (RingGeometry.ringOuterRadius - 10)
                            )
                    }

                    if showsNumbers && index < 9 {
                        Text("\(index + 1)")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(Color.primary.opacity(isSelected ? 0.85 : 0.38))
                            .offset(
                                x: CGFloat(cos(angle)) * RingGeometry.ringNumberRadius,
                                y: CGFloat(-sin(angle)) * RingGeometry.ringNumberRadius
                            )
                    }
                }
            }
        }
    }
}

// MARK: - ChildBand

struct ChildBand: View {
    @ObservedObject var model: RingModel
    let parentIndex: Int
    let parentItem: RingItem
    let children: [RingItem]
    let layout: RingGeometry.ChildLayout
    let selectedChild: Int?
    let style: RingStyle
    let tintHue: Double

    var body: some View {
        ZStack {
            Glass(
                RoundedSector(
                    innerRadius: RingGeometry.childInnerRadius,
                    outerRadius: RingGeometry.childOuterRadius,
                    startAngle: layout.bandStart,
                    endAngle: layout.bandEnd,
                    cornerRadius: 14
                ),
                style: style,
                tintHue: tintHue
            )

            if children.count > 1 {
                let dividerAngles: [Double] = (0..<(children.count - 1)).map { idx in
                    layout.centers[idx] - layout.spans[idx] * 0.5
                }
                RadialLines(
                    innerRadius: RingGeometry.childInnerRadius + 5,
                    outerRadius: RingGeometry.childOuterRadius - 5,
                    angles: dividerAngles
                )
                .stroke(Color.primary.opacity(0.08), lineWidth: 1)
            }

            if let selectedChild,
               selectedChild < children.count,
               children[selectedChild].slider == nil {
                let center = layout.centers[selectedChild]
                let halfSpan = max(layout.spans[selectedChild] * 0.5 - 0.02, 0.06)
                SliceHighlight(
                    innerRadius: RingGeometry.childInnerRadius + 2.5,
                    outerRadius: RingGeometry.childOuterRadius - 2.5,
                    startAngle: center + halfSpan,
                    endAngle: center - halfSpan,
                    accentColor: children[selectedChild].accentColor,
                    isPressing: model.isPressing
                )
            }

            ForEach(Array(children.enumerated()), id: \.element.id) { idx, child in
                let center = idx < layout.centers.count ? layout.centers[idx] : 0
                let span = idx < layout.spans.count ? layout.spans[idx] : 0.34
                let isSelected = selectedChild == idx

                if let slider = child.slider {
                    ArcSlider(
                        centerAngle: center,
                        span: span,
                        value: model.sliderValue(for: child) ?? slider.value(),
                        minSymbol: slider.minSymbol,
                        maxSymbol: slider.maxSymbol,
                        accentColor: child.accentColor,
                        isSelected: isSelected
                    )
                } else {
                    VStack(spacing: 2) {
                        RingIconView(
                            icon: child.icon,
                            size: 18,
                            accentColor: child.accentColor,
                            isSelected: isSelected
                        )
                    }
                    .scaleEffect(isSelected ? 1.2 : 1.0)
                    .offset(
                        x: CGFloat(cos(center)) * RingGeometry.childIconRadius,
                        y: CGFloat(-sin(center)) * RingGeometry.childIconRadius
                    )
                }
            }
        }
    }
}

// MARK: - ArcSlider

struct ArcSlider: View {
    let centerAngle: Double
    let span: Double
    let value: Double
    let minSymbol: String
    let maxSymbol: String
    let accentColor: Color
    let isSelected: Bool

    var body: some View {
        let clamped = value.clamped(to: 0.0...1.0)
        let pad = 0.11
        let trackStart = centerAngle + span * 0.5 - pad
        let trackEnd = centerAngle - span * 0.5 + pad
        let activeEnd = trackStart - (trackStart - trackEnd) * clamped

        let minIconAngle = centerAngle + span * 0.5 - 0.045
        let maxIconAngle = centerAngle - span * 0.5 + 0.045

        ZStack {
            ArcLine(
                radius: RingGeometry.childIconRadius,
                startAngle: trackStart,
                endAngle: trackEnd
            )
            .stroke(
                Color.primary.opacity(0.12),
                style: StrokeStyle(lineWidth: 7, lineCap: .round)
            )

            if clamped > 0.005 {
                ArcLine(
                    radius: RingGeometry.childIconRadius,
                    startAngle: trackStart,
                    endAngle: activeEnd
                )
                .stroke(
                    Color.primary.opacity(0.85),
                    style: StrokeStyle(lineWidth: 7, lineCap: .round)
                )
            }

            // Thumb knob
            Circle()
                .fill(Color.white)
                .overlay(Circle().strokeBorder(Color.black.opacity(0.18), lineWidth: 1))
                .frame(width: isSelected ? 13 : 11, height: isSelected ? 13 : 11)
                .shadow(color: .black.opacity(0.18), radius: 2, y: 1)
                .offset(
                    x: CGFloat(cos(activeEnd)) * RingGeometry.childIconRadius,
                    y: CGFloat(-sin(activeEnd)) * RingGeometry.childIconRadius
                )

            Image(systemName: minSymbol)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(Color.primary.opacity(0.55))
                .offset(
                    x: CGFloat(cos(minIconAngle)) * RingGeometry.childIconRadius,
                    y: CGFloat(-sin(minIconAngle)) * RingGeometry.childIconRadius
                )

            Image(systemName: maxSymbol)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(Color.primary.opacity(0.80))
                .offset(
                    x: CGFloat(cos(maxIconAngle)) * RingGeometry.childIconRadius,
                    y: CGFloat(-sin(maxIconAngle)) * RingGeometry.childIconRadius
                )
        }
    }
}

// MARK: - SliceHighlight

struct SliceHighlight: View {
    let innerRadius: CGFloat
    let outerRadius: CGFloat
    let startAngle: Double
    let endAngle: Double
    let accentColor: Color
    let isPressing: Bool

    var body: some View {
        let sector = RoundedSector(
            innerRadius: innerRadius,
            outerRadius: outerRadius,
            startAngle: startAngle,
            endAngle: endAngle,
            cornerRadius: 10
        )

        ZStack {
            sector.fill(Color.primary.opacity(isPressing ? 0.13 : 0.075))
            sector.stroke(Color.primary.opacity(0.14), lineWidth: 1.0)
        }
        .scaleEffect(isPressing ? 0.98 : 1.0)
    }
}

// MARK: - Hub

struct Hub: View {
    @ObservedObject var model: RingModel
    let style: RingStyle
    let tintHue: Double

    var body: some View {
        ZStack {
            Glass(
                Circle(),
                style: style,
                tintHue: tintHue
            )
            .frame(width: RingGeometry.hubRadius * 2, height: RingGeometry.hubRadius * 2)

            if model.pages.count > 1 && model.hubItem == nil {
                arrowHighlight(.top, isHot: model.hoveredArrow == .previous)
                arrowHighlight(.bottom, isHot: model.hoveredArrow == .next)

                Image(systemName: "chevron.up")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(Color.primary.opacity(model.hoveredArrow == .previous ? 0.85 : 0.32))
                    .offset(y: -38)

                Image(systemName: "chevron.down")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(Color.primary.opacity(model.hoveredArrow == .next ? 0.85 : 0.32))
                    .offset(y: 38)
            }

            if let inlineResult = model.inlineResult {
                VStack(spacing: 2) {
                    Text(inlineResult.title)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color.primary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)
                    Text(inlineResult.subtitle)
                        .font(.system(size: 9, weight: .regular))
                        .foregroundStyle(Color.primary.opacity(0.55))
                        .lineLimit(1)
                }
                .frame(width: 96)
            } else if let highlighted = model.highlighted {
                VStack(spacing: 4) {
                    Text(highlighted.title)
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(Color.primary)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .minimumScaleFactor(0.75)

                    if let detail = highlighted.detail, !detail.isEmpty {
                        Text(detail)
                            .font(.system(size: 9.5, weight: .medium))
                            .foregroundStyle(Color.primary.opacity(0.62))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 1.5)
                            .background(Capsule().fill(Color.primary.opacity(0.06)))
                            .lineLimit(1)
                    }
                }
                .frame(width: 98)
            } else if let hub = model.hubItem, !hub.hubControls.isEmpty {
                HubControls(
                    hubItem: hub,
                    selectedControl: model.selectedHubControl
                )
            } else {
                defaultCenterContent
            }
        }
    }

    @ViewBuilder
    private var defaultCenterContent: some View {
        VStack(spacing: 5) {
            WheelifyLogoView(size: 26)

            if model.pages.count > 1 {
                HStack(spacing: 4) {
                    ForEach(0..<model.pages.count, id: \.self) { idx in
                        Circle()
                            .fill(idx == model.page ? Color.primary.opacity(0.85) : Color.primary.opacity(0.22))
                            .frame(width: 4.5, height: 4.5)
                    }
                }
            } else {
                Text("wheelify")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(Color.primary.opacity(0.65))
            }
        }
    }

    private func arrowHighlight(_ part: HubPiece.Part, isHot: Bool) -> some View {
        let piece = HubPiece(part: part, radius: RingGeometry.hubRadius - 2)
        return ZStack {
            if isHot {
                piece.fill(Color.primary.opacity(0.08))
                piece.stroke(Color.primary.opacity(0.18), lineWidth: 1)
            }
        }
        .frame(width: RingGeometry.hubRadius * 2, height: RingGeometry.hubRadius * 2)
    }
}

// MARK: - HubControls (NowPlaying / Active Tool Center Controls)

struct HubControls: View {
    let hubItem: RingItem
    let selectedControl: Int?

    var body: some View {
        VStack(spacing: 5) {
            VStack(spacing: 1) {
                Text(hubItem.title)
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(Color.primary)
                    .lineLimit(1)

                if let detail = hubItem.detail, !detail.isEmpty {
                    Text(detail)
                        .font(.system(size: 8.5, weight: .regular))
                        .foregroundStyle(Color.primary.opacity(0.56))
                        .lineLimit(1)
                }
            }
            .frame(width: 88)

            HStack(spacing: 10) {
                ForEach(Array(hubItem.hubControls.enumerated()), id: \.element.id) { idx, ctl in
                    let isHot = selectedControl == idx
                    RingIconView(
                        icon: ctl.icon,
                        size: 12,
                        accentColor: Color.primary,
                        isSelected: isHot
                    )
                    .frame(width: 22, height: 22)
                    .background(
                        Circle()
                            .fill(Color.primary.opacity(isHot ? 0.14 : 0.06))
                    )
                    .scaleEffect(isHot ? 1.15 : 1.0)
                }
            }
        }
    }
}

// MARK: - RingIconView

struct RingIconView: View {
    let icon: RingIcon
    let size: CGFloat
    let accentColor: Color
    let isSelected: Bool

    var body: some View {
        switch icon {
        case .symbol(let name):
            Image(systemName: name)
                .font(.system(size: size * 0.76, weight: isSelected ? .semibold : .medium))
                .foregroundStyle(
                    isSelected
                        ? AnyShapeStyle(Color.primary)
                        : AnyShapeStyle(Color.primary.opacity(0.76))
                )
        case .image(let nsImage):
            Image(nsImage: nsImage)
                .resizable()
                .interpolation(.high)
                .aspectRatio(contentMode: .fit)
                .frame(width: size * 1.12, height: size * 1.12)
        }
    }
}

// MARK: - InlineCommandPill

struct InlineCommandPill: View {
    let query: String
    let result: InlineCommandResult?

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: result != nil ? "equal.circle.fill" : "magnifyingglass")
                .font(.system(size: 11.5, weight: .medium))
                .foregroundStyle(Color.primary.opacity(0.65))

            Text(query)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Color.primary)

            if let result {
                Text("=")
                    .font(.system(size: 11, weight: .regular))
                    .foregroundStyle(Color.primary.opacity(0.45))
                Text(result.title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color.primary)
                Text("⏎ copy")
                    .font(.system(size: 9.5, weight: .medium))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(Color.primary.opacity(0.08)))
                    .foregroundStyle(Color.primary.opacity(0.75))
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(
            Capsule()
                .fill(Color.white.opacity(0.97))
                .overlay(
                    Capsule()
                        .strokeBorder(Color.black.opacity(0.11), lineWidth: 1)
                )
        )
        .shadow(color: .black.opacity(0.10), radius: 8, y: 3)
    }
}
