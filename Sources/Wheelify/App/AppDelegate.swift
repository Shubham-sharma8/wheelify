import AppKit
import Combine
import Foundation
import SwiftUI

@MainActor
public final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    public let services = Services()
    private let hotKey = HotKey()
    private let clipboardHotKey = HotKey()
    private let notesHotKey = HotKey()
    private let mouseTrigger = MouseTrigger()
    private var mouseTriggerRetry: Timer?

    private var toolbox: Toolbox?
    private var ring: RingController?
    private var statusItem: NSStatusItem?
    private var pauseClipboardItem: NSMenuItem?
    private var openRingItem: NSMenuItem?
    private var settingsWindow: NSWindow?
    private var welcomeWindow: NSWindow?
    private var cancellables: Set<AnyCancellable> = []

    public func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        let tb = Toolbox(services: services)
        self.toolbox = tb

        let controller = RingController(
            settings: services.settings,
            itemsProvider: { tb.buildItems() },
            centerProvider: { tb.buildCenterItem() }
        )
        controller.onOpen = { [weak self] in
            self?.services.volume.refresh()
            self?.services.nowPlaying.refresh()
        }
        self.ring = controller

        setupHotKeys()
        setupMouseTrigger()
        setupStatusItem()
        observeSettings()

        if !UserDefaults.standard.bool(forKey: "hasSeenWelcomeV2") {
            UserDefaults.standard.set(true, forKey: "hasSeenWelcomeV2")
            openWelcome()
        }
    }

    private func setupHotKeys() {
        hotKey.onPress = { [weak self] in
            self?.ring?.press()
        }
        hotKey.onRelease = { [weak self] in
            self?.ring?.release()
        }
        hotKey.register(services.settings.keyCombo)

        clipboardHotKey.onPress = { [weak self] in
            self?.services.panels.showClipboard()
        }
        if let clipCombo = services.settings.clipboardKeyCombo {
            clipboardHotKey.register(clipCombo)
        }

        notesHotKey.onPress = { [weak self] in
            self?.services.panels.showNotes()
        }
        if let notesCombo = services.settings.notesKeyCombo {
            notesHotKey.register(notesCombo)
        }
    }

    private func setupMouseTrigger() {
        mouseTrigger.onPress = { [weak self] in
            self?.ring?.press()
        }
        mouseTrigger.onRelease = { [weak self] in
            self?.ring?.release()
        }
        mouseTrigger.setButton(services.settings.mouseTrigger)

        mouseTriggerRetry = Timer.scheduledTimer(withTimeInterval: 3.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                if !self.mouseTrigger.isWorking {
                    self.mouseTrigger.setButton(self.services.settings.mouseTrigger)
                }
            }
        }
    }

    private func observeSettings() {
        services.settings.$keyCombo
            .dropFirst()
            .sink { [weak self] combo in
                self?.hotKey.register(combo)
                self?.updateMenuShortcutLabels()
            }
            .store(in: &cancellables)

        services.settings.$clipboardKeyCombo
            .dropFirst()
            .sink { [weak self] combo in
                if let combo {
                    self?.clipboardHotKey.register(combo)
                } else {
                    self?.clipboardHotKey.unregister()
                }
            }
            .store(in: &cancellables)

        services.settings.$notesKeyCombo
            .dropFirst()
            .sink { [weak self] combo in
                if let combo {
                    self?.notesHotKey.register(combo)
                } else {
                    self?.notesHotKey.unregister()
                }
            }
            .store(in: &cancellables)

        services.settings.$mouseTrigger
            .dropFirst()
            .sink { [weak self] trigger in
                self?.mouseTrigger.setButton(trigger)
            }
            .store(in: &cancellables)
    }

    private func setupStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = item.button {
            button.image = Self.makeStatusBarIcon()
            button.toolTip = "Wheelify — Kinetic Radial Workspace"
        }

        let menu = NSMenu()
        menu.delegate = self

        let summon = NSMenuItem(
            title: "Summon Wheelify (\(services.settings.keyCombo.displayString))",
            action: #selector(openRingFromMenu),
            keyEquivalent: ""
        )
        summon.target = self
        menu.addItem(summon)
        openRingItem = summon

        menu.addItem(.separator())

        let clipboardItem = NSMenuItem(
            title: "Open Clipboard Manager",
            action: #selector(openClipboardFromMenu),
            keyEquivalent: ""
        )
        clipboardItem.target = self
        menu.addItem(clipboardItem)

        let notesItem = NSMenuItem(
            title: "Open Scratchpad & Notes",
            action: #selector(openNotesFromMenu),
            keyEquivalent: ""
        )
        notesItem.target = self
        menu.addItem(notesItem)

        let pauseClip = NSMenuItem(
            title: "Pause Clipboard Capture",
            action: #selector(togglePauseClipboard),
            keyEquivalent: ""
        )
        pauseClip.target = self
        menu.addItem(pauseClip)
        pauseClipboardItem = pauseClip

        menu.addItem(.separator())

        let settingsItem = NSMenuItem(
            title: "Wheelify Settings…",
            action: #selector(openSettings),
            keyEquivalent: ","
        )
        settingsItem.target = self
        menu.addItem(settingsItem)

        let welcomeItem = NSMenuItem(
            title: "Welcome & Setup Guide…",
            action: #selector(openWelcome),
            keyEquivalent: ""
        )
        welcomeItem.target = self
        menu.addItem(welcomeItem)

        menu.addItem(.separator())

        let quitItem = NSMenuItem(
            title: "Quit Wheelify",
            action: #selector(quitApp),
            keyEquivalent: "q"
        )
        quitItem.target = self
        menu.addItem(quitItem)

        item.menu = menu
        self.statusItem = item
    }

    public func menuWillOpen(_ menu: NSMenu) {
        updateMenuShortcutLabels()
        pauseClipboardItem?.state = services.settings.clipboardPaused ? .on : .off
    }

    private func updateMenuShortcutLabels() {
        openRingItem?.title = "Summon Wheelify (\(services.settings.keyCombo.displayString))"
    }

    @objc public func openRingFromMenu() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) { [weak self] in
            guard let self else { return }
            self.ring?.open()
        }
    }

    @objc private func openClipboardFromMenu() {
        services.panels.showClipboard()
    }

    @objc private func openNotesFromMenu() {
        services.panels.showNotes()
    }

    @objc public func togglePauseClipboard() {
        services.settings.clipboardPaused.toggle()
        Toast.show(
            services.settings.clipboardPaused ? "Clipboard Capture Paused" : "Clipboard Capture Resumed",
            style: .info
        )
    }

    @objc public func openSettings() {
        if let win = settingsWindow {
            NSApp.activate(ignoringOtherApps: true)
            win.makeKeyAndOrderFront(nil)
            return
        }

        let view = SettingsView(
            settings: services.settings,
            services: services,
            onSummonWheel: { [weak self] in
                self?.openRingFromMenu()
            }
        )
        let win = NSWindow(
            contentRect: CGRect(x: 0, y: 0, width: 740, height: 520),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        win.title = "Wheelify Settings"
        win.center()
        win.contentView = NSHostingView(rootView: view)
        win.isReleasedWhenClosed = false
        self.settingsWindow = win

        NSApp.activate(ignoringOtherApps: true)
        win.makeKeyAndOrderFront(nil)
    }

    @objc public func openWelcome() {
        if let win = welcomeWindow {
            NSApp.activate(ignoringOtherApps: true)
            win.makeKeyAndOrderFront(nil)
            return
        }

        let view = WelcomeView(
            settings: services.settings,
            onTestWheel: { [weak self] in
                self?.openRingFromMenu()
            },
            onFinish: { [weak self] in
                self?.welcomeWindow?.close()
            }
        )

        let win = NSWindow(
            contentRect: CGRect(x: 0, y: 0, width: 480, height: 390),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        win.title = "Welcome to Wheelify"
        win.center()
        win.contentView = NSHostingView(rootView: view)
        win.isReleasedWhenClosed = false
        self.welcomeWindow = win

        NSApp.activate(ignoringOtherApps: true)
        win.makeKeyAndOrderFront(nil)
    }

    @objc public func quitApp() {
        NSApp.terminate(nil)
    }

    private static func makeStatusBarIcon() -> NSImage {
        let size = NSSize(width: 18, height: 18)
        let image = NSImage(size: size, flipped: false) { rect in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            let center = CGPoint(x: rect.midX, y: rect.midY)

            // Outer segmented ring
            let slices = 6
            for i in 0..<slices {
                let start = Double(i) * (2.0 * .pi / Double(slices)) + 0.14
                let end = Double(i + 1) * (2.0 * .pi / Double(slices)) - 0.14
                ctx.beginPath()
                ctx.addArc(center: center, radius: 7.2, startAngle: start, endAngle: end, clockwise: false)
                ctx.setLineWidth(2.2)
                ctx.setLineCap(.round)
                ctx.setStrokeColor(NSColor.labelColor.cgColor)
                ctx.strokePath()
            }

            // Inner hub dot
            ctx.fillEllipse(in: CGRect(x: center.x - 2.3, y: center.y - 2.3, width: 4.6, height: 4.6))
            return true
        }
        image.isTemplate = true
        return image
    }
}
