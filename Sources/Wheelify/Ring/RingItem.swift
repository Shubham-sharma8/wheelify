import AppKit
import Foundation
import SwiftUI

public struct RingContext {
    public let cursor: CGPoint
    public let frontApp: NSRunningApplication?

    public init(cursor: CGPoint, frontApp: NSRunningApplication?) {
        self.cursor = cursor
        self.frontApp = frontApp
    }
}

public enum RingIcon {
    case symbol(String)
    case image(NSImage)
}

public struct RingSlider {
    public let value: () -> Double
    public let minSymbol: String
    public let maxSymbol: String
    public let span: Double
    public let onChange: @MainActor (Double) -> Void

    public init(
        value: @escaping () -> Double,
        minSymbol: String = "speaker.fill",
        maxSymbol: String = "speaker.wave.3.fill",
        span: Double = .pi * 0.42,
        onChange: @escaping @MainActor (Double) -> Void
    ) {
        self.value = value
        self.minSymbol = minSymbol
        self.maxSymbol = maxSymbol
        self.span = span
        self.onChange = onChange
    }
}

public struct RingItem: Identifiable {
    public let id: String
    public let title: String
    public let detail: String?
    public let icon: RingIcon
    public let accentColor: Color
    public let slider: RingSlider?
    public let children: [RingItem]
    public let hubControls: [RingItem]
    public let action: (@MainActor (RingContext) -> Void)?

    public init(
        id: String,
        title: String,
        detail: String? = nil,
        icon: RingIcon,
        accentColor: Color = Color(red: 0.11, green: 0.11, blue: 0.13),
        slider: RingSlider? = nil,
        children: [RingItem] = [],
        hubControls: [RingItem] = [],
        action: (@MainActor (RingContext) -> Void)? = nil
    ) {
        self.id = id
        self.title = title
        self.detail = detail
        self.icon = icon
        self.accentColor = accentColor
        self.slider = slider
        self.children = children
        self.hubControls = hubControls
        self.action = action
    }
}
