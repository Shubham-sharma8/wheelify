import AppKit
import Carbon
import Foundation
import SwiftUI

public final class RingPanel: NSPanel {
    public init(contentRect: CGRect) {
        super.init(
            contentRect: contentRect,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        self.isFloatingPanel = true
        self.level = .popUpMenu
        self.backgroundColor = .clear
        self.isOpaque = false
        self.hasShadow = false
        self.ignoresMouseEvents = false
        self.acceptsMouseMovedEvents = true
        self.appearance = NSAppearance(named: .aqua)
        self.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
    }

    override public var canBecomeKey: Bool {
        true
    }

    override public var canBecomeMain: Bool {
        false
    }
}

@MainActor
public final class RingController {
    public let model = RingModel()
    private var panel: RingPanel?
    private var center: CGPoint = .zero
    private var anchorCursor: CGPoint = .zero
    private var frontApp: NSRunningApplication?
    private var openedAt: Date = .distantPast
    private var sticky: Bool = false
    public private(set) var isOpen: Bool = false
    private var localMonitor: Any?
    private var globalMonitor: Any?
    private var scrollAccumulator: CGFloat = 0

    private let itemsProvider: () -> [RingItem]
    private let centerProvider: () -> RingItem?
    private let settings: AppSettings
    public var onOpen: (() -> Void)?

    public init(
        settings: AppSettings,
        itemsProvider: @escaping () -> [RingItem],
        centerProvider: @escaping () -> RingItem?
    ) {
        self.settings = settings
        self.itemsProvider = itemsProvider
        self.centerProvider = centerProvider

        self.model.haptic = { [weak settings] pattern in
            guard settings?.hapticsEnabled == true else { return }
            NSHapticFeedbackManager.defaultPerformer.perform(pattern, performanceTime: .now)
        }

        self.model.inlineEvaluator = { query in
            if let mathVal = Calculator.evaluate(query) {
                let formatted = Calculator.format(mathVal)
                return InlineCommandResult(
                    title: formatted,
                    subtitle: "Math • ⏎ to copy",
                    copyValue: formatted
                )
            }
            if let unitConv = Units.shared.convert(query) {
                return InlineCommandResult(
                    title: unitConv.primaryText,
                    subtitle: unitConv.secondaryText,
                    copyValue: unitConv.primaryText
                )
            }
            return nil
        }
    }

    public func press() {
        if isOpen {
            if sticky {
                close()
            }
            return
        }
        open()
    }

    public func release() {
        guard isOpen, !sticky else { return }
        let elapsed = Date().timeIntervalSince(openedAt)
        if elapsed < 0.23 && model.selectedIndex == nil && model.selectedHubControl == nil && model.hoveredArrow == nil {
            sticky = true
            return
        }
        triggerCurrentSelection()
    }

    public func open() {
        onOpen?()
        frontApp = NSWorkspace.shared.frontmostApplication
        let mouse = NSEvent.mouseLocation
        anchorCursor = mouse

        let panelDim = RingGeometry.canvasSize + 60
        let half = panelDim * 0.5
        let screen = NSScreen.screens.first(where: { NSMouseInRect(mouse, $0.frame, false) }) ?? NSScreen.main
        if let vf = screen?.visibleFrame {
            let clampedX = mouse.x.clamped(to: (vf.minX + half)...(vf.maxX - half))
            let clampedY = mouse.y.clamped(to: (vf.minY + half)...(vf.maxY - half))
            center = CGPoint(x: clampedX, y: clampedY)
        } else {
            center = mouse
        }

        model.scale = settings.ringSize.scale
        model.showsNumbers = settings.showShortcutNumbers
        model.reset(
            items: itemsProvider(),
            center: centerProvider(),
            capacity: settings.ringCapacity
        )

        let rect = CGRect(
            x: center.x - half,
            y: center.y - half,
            width: panelDim,
            height: panelDim
        )

        if panel == nil {
            let newPanel = RingPanel(contentRect: rect)
            let host = NSHostingView(rootView: RingView(model: model, settings: settings))
            host.frame = CGRect(origin: .zero, size: rect.size)
            newPanel.contentView = host
            panel = newPanel
        } else {
            panel?.setFrame(rect, display: true)
        }
        panel?.appearance = NSAppearance(named: settings.ringStyle.isLightTheme ? .aqua : .darkAqua)

        openedAt = Date()
        sticky = false
        isOpen = true
        scrollAccumulator = 0

        panel?.makeKeyAndOrderFront(nil)
        withAnimation(.spring(response: 0.22, dampingFraction: 0.76)) {
            model.isShown = true
        }

        installMonitors()
    }

    public func close() {
        guard isOpen else { return }
        isOpen = false
        sticky = false
        removeMonitors()
        withAnimation(.easeOut(duration: 0.14)) {
            model.isShown = false
        }
        let panelToOrderOut = panel
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak self] in
            guard self?.isOpen == false else { return }
            panelToOrderOut?.orderOut(nil)
        }
    }

    private func triggerCurrentSelection() {
        if let arrow = model.hoveredArrow {
            model.turnPage(arrow == .previous ? -1 : 1)
            return
        }

        if let inline = model.inlineResult {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(inline.copyValue, forType: .string)
            Toast.show("Copied \(inline.copyValue)", style: .success)
            close()
            return
        }

        let context = RingContext(cursor: anchorCursor, frontApp: frontApp)
        if let item = model.highlighted {
            if item.slider != nil {
                close()
                return
            }
            if let action = item.action {
                close()
                action(context)
                return
            }
            if !item.children.isEmpty, let firstAction = item.children.first?.action {
                close()
                firstAction(context)
                return
            }
        }
        close()
    }

    private func installMonitors() {
        removeMonitors()

        let mask: NSEvent.EventTypeMask = [
            .mouseMoved,
            .leftMouseDragged,
            .otherMouseDragged,
            .leftMouseDown,
            .leftMouseUp,
            .rightMouseDown,
            .scrollWheel,
            .keyDown
        ]

        localMonitor = NSEvent.addLocalMonitorForEvents(matching: mask) { [weak self] event in
            guard let self, self.isOpen else { return event }
            return self.handleEvent(event)
        }

        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: [
            .mouseMoved,
            .leftMouseDragged,
            .otherMouseDragged,
            .leftMouseDown,
            .leftMouseUp,
            .rightMouseDown,
            .scrollWheel
        ]) { [weak self] event in
            Task { @MainActor in
                guard let self, self.isOpen else { return }
                _ = self.handleEvent(event)
            }
        }
    }

    private func removeMonitors() {
        if let localMonitor {
            NSEvent.removeMonitor(localMonitor)
            self.localMonitor = nil
        }
        if let globalMonitor {
            NSEvent.removeMonitor(globalMonitor)
            self.globalMonitor = nil
        }
    }

    @discardableResult
    private func handleEvent(_ event: NSEvent) -> NSEvent? {
        switch event.type {
        case .mouseMoved, .leftMouseDragged, .otherMouseDragged:
            let loc = NSEvent.mouseLocation
            model.updateSelection(dx: loc.x - center.x, dy: loc.y - center.y)
            return event

        case .leftMouseDown:
            let loc = NSEvent.mouseLocation
            let dist = hypot(loc.x - center.x, loc.y - center.y)
            if dist > (RingGeometry.canvasSize * 0.5) {
                close()
                return nil
            }
            model.isPressing = true
            model.updateSelection(dx: loc.x - center.x, dy: loc.y - center.y)
            return nil

        case .leftMouseUp:
            model.isPressing = false
            triggerCurrentSelection()
            return nil

        case .rightMouseDown:
            close()
            return nil

        case .scrollWheel:
            scrollAccumulator += event.scrollingDeltaY
            if abs(scrollAccumulator) > 24 {
                let dir = scrollAccumulator > 0 ? -1 : 1
                scrollAccumulator = 0
                model.turnPage(dir)
            }
            return nil

        case .keyDown:
            return handleKeyDown(event)

        default:
            return event
        }
    }

    private func handleKeyDown(_ event: NSEvent) -> NSEvent? {
        let code = Int(event.keyCode)
        if code == kVK_Escape {
            if !model.searchQuery.isEmpty {
                model.updateSearchQuery("")
                return nil
            }
            close()
            return nil
        }

        if code == kVK_Return || code == kVK_ANSI_KeypadEnter {
            triggerCurrentSelection()
            return nil
        }

        if code == kVK_LeftArrow || code == kVK_UpArrow {
            model.turnPage(-1)
            return nil
        }

        if code == kVK_RightArrow || code == kVK_DownArrow {
            model.turnPage(1)
            return nil
        }

        if code == kVK_Delete {
            if !model.searchQuery.isEmpty {
                model.updateSearchQuery(String(model.searchQuery.dropLast()))
            }
            return nil
        }

        if event.modifierFlags.contains(.command) {
            if let chars = event.charactersIgnoringModifiers?.lowercased() {
                if chars == "v", let pasted = NSPasteboard.general.string(forType: .string) {
                    let singleLine = pasted.replacingOccurrences(of: "\n", with: " ").trimmingCharacters(in: .whitespacesAndNewlines)
                    model.updateSearchQuery(model.searchQuery + singleLine)
                    return nil
                }
                if chars == "c", let inline = model.inlineResult {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(inline.copyValue, forType: .string)
                    Toast.show("Copied \(inline.copyValue)", style: .success)
                    return nil
                }
            }
            return event
        }

        // Number shortcuts 1..9 when searchQuery is empty
        if model.searchQuery.isEmpty {
            let numberKeyMap: [Int: Int] = [
                kVK_ANSI_1: 0, kVK_ANSI_2: 1, kVK_ANSI_3: 2,
                kVK_ANSI_4: 3, kVK_ANSI_5: 4, kVK_ANSI_6: 5,
                kVK_ANSI_7: 6, kVK_ANSI_8: 7, kVK_ANSI_9: 8
            ]
            if let sliceIdx = numberKeyMap[code], sliceIdx < model.items.count {
                model.selectTool(at: sliceIdx)
                let item = model.items[sliceIdx]
                if item.children.isEmpty {
                    triggerCurrentSelection()
                }
                return nil
            }
        }

        // Inline command/search bar typing
        if settings.enablesInlineCommandBar,
           let chars = event.charactersIgnoringModifiers,
           !chars.isEmpty,
           let scalar = chars.unicodeScalars.first,
           CharacterSet.alphanumerics.union(.punctuationCharacters).union(.symbols).union(.whitespaces).contains(scalar) {
            if chars == "/" && model.searchQuery.isEmpty {
                return nil
            }
            model.updateSearchQuery(model.searchQuery + chars)
            return nil
        }

        return nil
    }
}
