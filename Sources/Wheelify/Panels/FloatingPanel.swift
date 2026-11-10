import AppKit
import Combine
import Foundation
import SwiftUI

// MARK: - FloatingPanel

public final class FloatingPanel: NSPanel {
    @MainActor
    public final class Presence: ObservableObject {
        @Published public var isShown: Bool = false
        @Published public var anchor: UnitPoint = .center
        public init() {}
    }

    public var closesWhenInactive: Bool = true
    public var positionKey: String?
    public let presence = Presence()
    private var resignObserver: Any?
    private var moveObserver: Any?

    public init(
        contentRect: CGRect,
        closesWhenInactive: Bool = true,
        positionKey: String? = nil
    ) {
        self.closesWhenInactive = closesWhenInactive
        self.positionKey = positionKey
        super.init(
            contentRect: contentRect,
            styleMask: [.borderless, .nonactivatingPanel, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        self.isFloatingPanel = true
        self.level = .floating
        self.backgroundColor = .clear
        self.isOpaque = false
        self.hasShadow = true
        self.isMovableByWindowBackground = false
        self.appearance = NSAppearance(named: .aqua)
        self.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]

        resignObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.didResignKeyNotification,
            object: self,
            queue: .main
        ) { [weak self] _ in
            guard let self, self.closesWhenInactive else { return }
            Task { @MainActor in
                self.dismiss()
            }
        }

        moveObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.didMoveNotification,
            object: self,
            queue: .main
        ) { [weak self] _ in
            guard let self, let key = self.positionKey else { return }
            let origin = self.frame.origin
            UserDefaults.standard.set([origin.x, origin.y], forKey: "panelPosition.\(key)")
        }
    }

    deinit {
        if let resignObserver { NotificationCenter.default.removeObserver(resignObserver) }
        if let moveObserver { NotificationCenter.default.removeObserver(moveObserver) }
    }

    override public var canBecomeKey: Bool { true }
    override public var canBecomeMain: Bool { false }

    override public func cancelOperation(_ sender: Any?) {
        Task { @MainActor in
            dismiss()
        }
    }

    @MainActor
    public func present(at point: CGPoint, size: CGSize) {
        var origin = CGPoint(x: point.x - size.width * 0.5, y: point.y - size.height * 0.5)
        if let key = positionKey,
           let coords = UserDefaults.standard.array(forKey: "panelPosition.\(key)") as? [Double],
           coords.count == 2 {
            origin = CGPoint(x: coords[0], y: coords[1])
        }

        let screen = NSScreen.screens.first(where: { NSMouseInRect(point, $0.frame, false) }) ?? NSScreen.main
        if let vf = screen?.visibleFrame {
            origin.x = origin.x.clamped(to: (vf.minX + 12)...max(vf.minX + 12, vf.maxX - size.width - 12))
            origin.y = origin.y.clamped(to: (vf.minY + 12)...max(vf.minY + 12, vf.maxY - size.height - 12))
        }

        setFrame(CGRect(origin: origin, size: size), display: true)
        NSApp.activate(ignoringOtherApps: true)
        makeKeyAndOrderFront(nil)
        withAnimation(.spring(response: 0.24, dampingFraction: 0.80)) {
            presence.isShown = true
        }
    }

    @MainActor
    public func dismiss() {
        guard isVisible else { return }
        withAnimation(.easeOut(duration: 0.14)) {
            presence.isShown = false
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak self] in
            guard let self, !self.presence.isShown else { return }
            self.orderOut(nil)
        }
    }
}

// MARK: - WindowDragArea & PanelHeader

public struct WindowDragArea<Content: View>: View {
    private let content: Content

    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    public var body: some View {
        content
            .background(DragHandleRepresentable())
    }

    private struct DragHandleRepresentable: NSViewRepresentable {
        func makeNSView(context: Context) -> NSView {
            DraggableView()
        }
        func updateNSView(_ nsView: NSView, context: Context) {}

        private final class DraggableView: NSView {
            override var mouseDownCanMoveWindow: Bool { true }
            override func mouseDown(with event: NSEvent) {
                window?.performDrag(with: event)
            }
        }
    }
}

private struct WheelifySettingsKey: EnvironmentKey {
    static let defaultValue: AppSettings? = nil
}

public extension EnvironmentValues {
    var wheelifySettings: AppSettings? {
        get { self[WheelifySettingsKey.self] }
        set { self[WheelifySettingsKey.self] = newValue }
    }
}

public struct PanelHeader<Trailing: View>: View {
    @Environment(\.wheelifySettings) private var settings
    public let title: String
    public let symbol: String
    public let accent: Color
    public let onClose: () -> Void
    public let trailing: Trailing

    public init(
        title: String,
        symbol: String,
        accent: Color = Color(red: 0.11, green: 0.11, blue: 0.13),
        onClose: @escaping () -> Void,
        @ViewBuilder trailing: () -> Trailing
    ) {
        self.title = title
        self.symbol = symbol
        self.accent = accent
        self.onClose = onClose
        self.trailing = trailing()
    }

    public var body: some View {
        WindowDragArea {
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(Color.primary.opacity(0.06))
                        .overlay(
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .strokeBorder(Color.primary.opacity(0.10), lineWidth: 1)
                        )
                        .frame(width: 26, height: 26)
                    Image(systemName: symbol)
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(Color.primary.opacity(0.88))
                }

                Text(title)
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(Color.primary)

                Spacer()

                trailing

                if let settings {
                    Menu {
                        Section("Surface Theme") {
                            ForEach(RingStyle.allCases) { style in
                                Button {
                                    settings.ringStyle = style
                                } label: {
                                    Label(
                                        settings.ringStyle == style ? "✓ \(style.label)" : style.label,
                                        systemImage: style.symbol
                                    )
                                }
                            }
                        }
                    } label: {
                        Image(systemName: settings.ringStyle.symbol)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(Color.primary.opacity(0.68))
                            .frame(width: 24, height: 24)
                            .background(Circle().fill(Color.primary.opacity(0.06)))
                            .overlay(
                                Circle()
                                    .strokeBorder(Color.primary.opacity(0.10), lineWidth: 1)
                            )
                    }
                    .menuStyle(.borderlessButton)
                    .menuIndicator(.hidden)
                    .frame(width: 24, height: 24)
                    .help("Change Surface Theme")
                }

                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(Color.primary.opacity(0.68))
                        .frame(width: 24, height: 24)
                        .background(Circle().fill(Color.primary.opacity(0.06)))
                        .overlay(
                            Circle()
                                .strokeBorder(Color.primary.opacity(0.10), lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)
                .help("Close Panel (Esc)")
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
        }
    }
}

extension PanelHeader where Trailing == EmptyView {
    public init(
        title: String,
        symbol: String,
        accent: Color = Color(red: 0.11, green: 0.11, blue: 0.13),
        onClose: @escaping () -> Void
    ) {
        self.init(title: title, symbol: symbol, accent: accent, onClose: onClose) {
            EmptyView()
        }
    }
}

// MARK: - PanelSurface Wrapper

public struct PanelSurface<Content: View>: View {
    @ObservedObject var presence: FloatingPanel.Presence
    @ObservedObject var settings: AppSettings
    var onStyleChange: ((RingStyle) -> Void)?
    let content: Content

    public init(
        presence: FloatingPanel.Presence,
        settings: AppSettings,
        onStyleChange: ((RingStyle) -> Void)? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.presence = presence
        self.settings = settings
        self.onStyleChange = onStyleChange
        self.content = content()
    }

    private var style: RingStyle {
        settings.ringStyle
    }

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
        ZStack {
            VisualEffectBackground(
                material: style.isLightTheme ? .popover : .hudWindow,
                blendingMode: .behindWindow,
                state: .active,
                isLight: style.isLightTheme
            )
            .clipShape(shape)

            shape.fill(surfaceGradient)

            content
                .environment(\.colorScheme, style.colorScheme)
                .preferredColorScheme(style.colorScheme)
                .environment(\.wheelifySettings, settings)
                .clipShape(shape)

            shape.strokeBorder(borderGradient, lineWidth: 1.0)
                .allowsHitTesting(false)
        }
        .scaleEffect(presence.isShown ? 1.0 : 0.96)
        .opacity(presence.isShown ? 1.0 : 0.0)
        .onChange(of: settings.ringStyle) { _, newStyle in
            onStyleChange?(newStyle)
        }
    }

    private var surfaceGradient: LinearGradient {
        switch style {
        case .daylightGlass:
            return LinearGradient(
                colors: [
                    Color(red: 0.995, green: 0.995, blue: 0.992).opacity(0.97),
                    Color(red: 0.976, green: 0.976, blue: 0.972).opacity(0.96)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        case .liquidGlass:
            return LinearGradient(
                colors: [
                    Color.white.opacity(0.88),
                    Color(red: 0.965, green: 0.968, blue: 0.976).opacity(0.85)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .studio:
            return LinearGradient(
                colors: [
                    Color(red: 0.969, green: 0.969, blue: 0.961).opacity(0.98),
                    Color(red: 0.952, green: 0.952, blue: 0.945).opacity(0.97)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        case .native:
            return LinearGradient(
                colors: [
                    Color.white.opacity(0.94),
                    Color(white: 0.965).opacity(0.94)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        case .tinted:
            return LinearGradient(
                colors: [
                    Color(hue: settings.ringTintHue, saturation: 0.08, brightness: 0.99).opacity(0.95),
                    Color(hue: settings.ringTintHue, saturation: 0.12, brightness: 0.96).opacity(0.94)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .obsidian:
            return LinearGradient(
                colors: [
                    Color(red: 0.10, green: 0.10, blue: 0.11).opacity(0.96),
                    Color(red: 0.06, green: 0.06, blue: 0.07).opacity(0.98)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        case .aurora:
            return LinearGradient(
                colors: [
                    Color(red: 0.13, green: 0.14, blue: 0.17).opacity(0.95),
                    Color(red: 0.09, green: 0.10, blue: 0.12).opacity(0.97)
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
                    Color.black.opacity(0.11),
                    Color.black.opacity(0.08)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        } else {
            return LinearGradient(
                colors: [
                    Color.white.opacity(0.15),
                    Color.white.opacity(0.08)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        }
    }
}

// MARK: - Panels Coordinator

@MainActor
public final class Panels {
    private var panels: [String: FloatingPanel] = [:]
    public weak var services: Services?

    public init() {}

    public func show<Content: View>(
        id: String,
        size: CGSize,
        near cursor: CGPoint,
        closesWhenInactive: Bool = true,
        positionKey: String? = nil,
        @ViewBuilder content: @escaping (_ dismiss: @escaping () -> Void) -> Content
    ) {
        let activeSettings = services?.settings ?? AppSettings()
        let panel: FloatingPanel
        if let existing = panels[id] {
            panel = existing
            panel.closesWhenInactive = closesWhenInactive
            panel.positionKey = positionKey
        } else {
            panel = FloatingPanel(
                contentRect: CGRect(origin: .zero, size: size),
                closesWhenInactive: closesWhenInactive,
                positionKey: positionKey
            )
            panels[id] = panel
        }

        panel.appearance = NSAppearance(named: activeSettings.ringStyle.isLightTheme ? .aqua : .darkAqua)

        let dismissAction: () -> Void = { [weak panel] in
            panel?.dismiss()
        }

        let root = PanelSurface(
            presence: panel.presence,
            settings: activeSettings,
            onStyleChange: { [weak panel] newStyle in
                panel?.appearance = NSAppearance(named: newStyle.isLightTheme ? .aqua : .darkAqua)
            }
        ) {
            content(dismissAction)
        }
        .frame(width: size.width, height: size.height)

        panel.contentView = NSHostingView(rootView: root)
        panel.present(at: cursor, size: size)
    }

    public func dismiss(_ id: String) {
        panels[id]?.dismiss()
    }

    public func dismissAll() {
        for panel in panels.values {
            panel.dismiss()
        }
    }

    public func showClipboard(near cursor: CGPoint? = nil) {
        guard let services else { return }
        let pt = cursor ?? NSEvent.mouseLocation
        let frontApp = NSWorkspace.shared.frontmostApplication
        show(
            id: "clipboard",
            size: CGSize(width: 440, height: 480),
            near: pt,
            closesWhenInactive: true
        ) { dismiss in
            ClipboardPickerView(
                store: services.clipboard,
                onPick: { item in
                    dismiss()
                    services.clipboard.paste(item, into: frontApp)
                },
                onClose: dismiss
            )
        }
    }

    public func showNotes(near cursor: CGPoint? = nil) {
        guard let services else { return }
        let pt = cursor ?? NSEvent.mouseLocation
        show(
            id: "notes",
            size: CGSize(width: 480, height: 420),
            near: pt,
            closesWhenInactive: false,
            positionKey: "notes"
        ) { dismiss in
            NotesView(store: services.notes, onClose: dismiss)
        }
    }
}
