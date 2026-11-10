import AppKit
import Combine
import Foundation
import SwiftUI

public struct InlineCommandResult: Equatable {
    public let title: String
    public let subtitle: String
    public let copyValue: String

    public init(title: String, subtitle: String, copyValue: String) {
        self.title = title
        self.subtitle = subtitle
        self.copyValue = copyValue
    }
}

@MainActor
public final class RingModel: ObservableObject {
    public enum HubArrow: Equatable {
        case previous
        case next
    }

    @Published public var pages: [[RingItem]] = [[]]
    @Published public var page: Int = 0
    @Published public var dialProgress: Double = 0
    @Published public var selectedIndex: Int?
    @Published public var selectedChild: Int?
    @Published public var expandedIndex: Int?
    @Published public var hoveredArrow: HubArrow?
    @Published public var hubOwner: Int?
    @Published public var selectedHubControl: Int?
    @Published public var ambientHub: RingItem?
    @Published public var isPressing: Bool = false
    @Published public var highlightAngle: Double = .pi / 2.0
    @Published public var childHighlightAngle: Double = .pi / 2.0
    @Published public var highlightKey: Int = 0
    @Published public var childHighlightKey: Int = 0
    @Published public var isShown: Bool = false
    @Published public var showsNumbers: Bool = true
    @Published public var scale: CGFloat = 1.0
    @Published public var sliderValues: [String: Double] = [:]

    // Advanced Wheelify Inline Filter / Quick Command state
    @Published public var searchQuery: String = ""
    @Published public var inlineResult: InlineCommandResult?
    @Published public var pointerAngle: Double?

    private var allItems: [RingItem] = []
    private var ringCapacity: Int = 8
    public var haptic: (NSHapticFeedbackManager.FeedbackPattern) -> Void = { _ in }
    public var inlineEvaluator: ((String) -> InlineCommandResult?)?

    public init() {}

    public var items: [RingItem] {
        guard !pages.isEmpty else { return [] }
        let safePage = min(max(page, 0), pages.count - 1)
        return pages[safePage]
    }

    public var hubItem: RingItem? {
        if let owner = hubOwner, owner >= 0, owner < items.count {
            let item = items[owner]
            if !item.hubControls.isEmpty {
                return item
            }
        }
        return ambientHub
    }

    public var highlighted: RingItem? {
        if let selectedHubControl, let hub = hubItem, selectedHubControl < hub.hubControls.count {
            return hub.hubControls[selectedHubControl]
        }
        if let expandedIndex, expandedIndex < items.count,
           let selectedChild, selectedChild < items[expandedIndex].children.count {
            return items[expandedIndex].children[selectedChild]
        }
        if let selectedIndex, selectedIndex < items.count {
            return items[selectedIndex]
        }
        return nil
    }

    public func reset(items: [RingItem], center: RingItem?, capacity: Int = 8) {
        self.allItems = items
        self.ringCapacity = max(4, min(capacity, 12))
        self.ambientHub = center
        self.searchQuery = ""
        self.inlineResult = nil
        self.pointerAngle = nil
        rebuildPages(from: items)
        clearSelection()

        var initialSliders: [String: Double] = [:]
        for item in items {
            for child in item.children {
                if let slider = child.slider {
                    initialSliders[child.id] = slider.value()
                }
            }
        }
        self.sliderValues = initialSliders
    }

    public func updateSearchQuery(_ query: String) {
        searchQuery = query
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            inlineResult = nil
            rebuildPages(from: allItems)
            clearSelection()
            return
        }

        if let evaluated = inlineEvaluator?(trimmed) {
            inlineResult = evaluated
        } else {
            inlineResult = nil
        }

        let filtered = allItems.filter { item in
            if item.title.localizedCaseInsensitiveContains(trimmed) { return true }
            if let detail = item.detail, detail.localizedCaseInsensitiveContains(trimmed) { return true }
            return item.children.contains { $0.title.localizedCaseInsensitiveContains(trimmed) }
        }

        rebuildPages(from: filtered.isEmpty ? allItems : filtered)
        if !filtered.isEmpty {
            selectTool(at: 0)
        } else {
            clearSelection()
        }
    }

    private func rebuildPages(from source: [RingItem]) {
        guard !source.isEmpty else {
            pages = [[]]
            page = 0
            dialProgress = 0
            return
        }
        var chunks: [[RingItem]] = []
        var idx = 0
        while idx < source.count {
            let end = min(idx + ringCapacity, source.count)
            chunks.append(Array(source[idx..<end]))
            idx = end
        }
        pages = chunks
        page = 0
        dialProgress = 0
    }

    public func clearSelection() {
        selectedIndex = nil
        selectedChild = nil
        expandedIndex = nil
        hoveredArrow = nil
        selectedHubControl = nil
        isPressing = false
    }

    public func selectTool(at index: Int) {
        let currentItems = items
        guard index >= 0, index < currentItems.count else { return }
        let angle = RingGeometry.sliceAngle(index: index, count: currentItems.count)

        if selectedIndex != index {
            haptic(.alignment)
        }
        withAnimation(.spring(response: 0.24, dampingFraction: 0.78)) {
            selectedIndex = index
            selectedChild = nil
            hoveredArrow = nil
            selectedHubControl = nil
            highlightAngle = angle
            highlightKey += 1

            let item = currentItems[index]
            if !item.children.isEmpty {
                expandedIndex = index
            } else {
                expandedIndex = nil
            }
            if !item.hubControls.isEmpty {
                hubOwner = index
            }
        }
    }

    public func turnPage(_ delta: Int, animation: Animation = .spring(response: 0.28, dampingFraction: 0.82)) {
        guard pages.count > 1 else { return }
        let next = (page + delta + pages.count) % pages.count
        guard next != page else { return }
        haptic(.generic)
        withAnimation(animation) {
            page = next
            dialProgress = Double(next)
            selectedIndex = nil
            selectedChild = nil
            expandedIndex = nil
            selectedHubControl = nil
        }
    }

    public func childLayout(of index: Int) -> RingGeometry.ChildLayout {
        let currentItems = items
        guard index >= 0, index < currentItems.count else {
            return RingGeometry.ChildLayout(centers: [], spans: [], bandStart: 0, bandEnd: 0)
        }
        let parentAngle = RingGeometry.sliceAngle(index: index, count: currentItems.count)
        return RingGeometry.childLayout(parent: parentAngle, children: currentItems[index].children)
    }

    public func sliderValue(for item: RingItem) -> Double? {
        if let cached = sliderValues[item.id] {
            return cached
        }
        return item.slider?.value()
    }

    public func updateSelection(dx: CGFloat, dy: CGFloat) {
        let scaledDx = dx / max(scale, 0.5)
        let scaledDy = dy / max(scale, 0.5)
        let dist = hypot(scaledDx, scaledDy)
        let theta = atan2(Double(scaledDy), Double(scaledDx))
        pointerAngle = dist > 18 ? theta : nil

        let currentItems = items
        guard !currentItems.isEmpty else { return }

        // 1. Center Hub Zone (< 55pt)
        if dist < RingGeometry.hubRadius {
            selectedIndex = nil
            selectedChild = nil

            // Check if hub has interactive controls (e.g., NowPlaying or tool hubControls)
            if let hub = hubItem, !hub.hubControls.isEmpty {
                hoveredArrow = nil
                if scaledDy < -6 && dist > 12 {
                    let count = hub.hubControls.count
                    let normalizedX = Double((scaledDx + 42) / 84).clamped(to: 0...0.999)
                    let ctlIdx = Int(normalizedX * Double(count))
                    if selectedHubControl != ctlIdx {
                        selectedHubControl = ctlIdx
                        haptic(.alignment)
                    }
                } else {
                    selectedHubControl = nil
                }
                return
            }

            // Multi-page arrow check in center hub
            selectedHubControl = nil
            if pages.count > 1 && dist > 16 {
                if scaledDy > 10 && abs(scaledDx) < 34 {
                    if hoveredArrow != .previous {
                        hoveredArrow = .previous
                        haptic(.alignment)
                    }
                } else if scaledDy < -10 && abs(scaledDx) < 34 {
                    if hoveredArrow != .next {
                        hoveredArrow = .next
                        haptic(.alignment)
                    }
                } else {
                    hoveredArrow = nil
                }
            } else {
                hoveredArrow = nil
            }
            return
        }

        hoveredArrow = nil
        selectedHubControl = nil

        // Deadband between Hub and Main Ring (55..<61pt)
        if dist < RingGeometry.ringInnerRadius {
            return
        }

        // 2. Outer Child Band Zone (>= 148pt) when an item with children is expanded
        if dist >= RingGeometry.ringOuterRadius,
           let expanded = expandedIndex,
           expanded < currentItems.count,
           !currentItems[expanded].children.isEmpty {
            let layout = childLayout(of: expanded)
            if let childIdx = RingGeometry.nearestChild(theta: theta, in: layout) {
                let childAngle = layout.centers[childIdx]
                if selectedChild != childIdx {
                    haptic(.alignment)
                    withAnimation(.spring(response: 0.20, dampingFraction: 0.80)) {
                        selectedChild = childIdx
                        selectedIndex = expanded
                        childHighlightAngle = childAngle
                        childHighlightKey += 1
                    }
                }
                adjustSlider(parent: expanded, child: childIdx, theta: theta, layout: layout)
                return
            }
        }

        // 3. Main Ring Annulus Zone (61..<148pt, or >=148pt if not in an expanded child band)
        let nearest = RingGeometry.nearestIndex(theta: theta, count: currentItems.count)
        let targetAngle = RingGeometry.sliceAngle(index: nearest, count: currentItems.count)

        if selectedIndex != nearest || selectedChild != nil {
            if selectedIndex != nearest {
                haptic(.alignment)
            }
            withAnimation(.spring(response: 0.22, dampingFraction: 0.78)) {
                selectedIndex = nearest
                selectedChild = nil
                let delta = RingGeometry.shortestAngularDelta(from: highlightAngle, to: targetAngle)
                highlightAngle += delta
                highlightKey += 1

                let item = currentItems[nearest]
                if !item.children.isEmpty {
                    expandedIndex = nearest
                } else {
                    expandedIndex = nil
                }
                if !item.hubControls.isEmpty {
                    hubOwner = nearest
                } else {
                    hubOwner = nil
                }
            }
        }
    }

    private func adjustSlider(parent: Int, child: Int, theta: Double, layout: RingGeometry.ChildLayout) {
        let currentItems = items
        guard parent < currentItems.count else { return }
        let children = currentItems[parent].children
        guard child < children.count, let slider = children[child].slider else { return }

        let center = layout.centers[child]
        let span = max(slider.span, 0.25)
        // Slider goes clockwise from `center + span/2` (0.0) to `center - span/2` (1.0)
        let deltaFromCenter = RingGeometry.shortestAngularDelta(from: center, to: theta)
        let progress = (0.5 - (deltaFromCenter / span)).clamped(to: 0.0...1.0)

        let childID = children[child].id
        let previous = sliderValues[childID] ?? slider.value()
        if abs(progress - previous) > 0.005 {
            sliderValues[childID] = progress
            slider.onChange(progress)
        }
    }
}

extension Comparable {
    public func clamped(to limits: ClosedRange<Self>) -> Self {
        min(max(self, limits.lowerBound), limits.upperBound)
    }
}
