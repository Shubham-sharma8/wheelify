import AppKit
import Foundation
import SwiftUI

@MainActor
public protocol RingTool {
    func makeItem() -> RingItem
}

@MainActor
public final class Toolbox {
    public let services: Services

    public init(services: Services) {
        self.services = services
    }

    public func buildItems() -> [RingItem] {
        services.settings.enabledTools.map { kind in
            makeTool(for: kind).makeItem()
        }
    }

    public func buildCenterItem() -> RingItem? {
        guard services.settings.showCenterNowPlaying else { return nil }
        return NowPlayingCenter.makeItem(nowPlaying: services.nowPlaying)
    }

    public func makeTool(for kind: ToolKind) -> RingTool {
        switch kind {
        case .clipboard:
            return ClipboardTool(services: services)
        case .calculator:
            return CalculatorTool(services: services)
        case .clock:
            return ClockTool(services: services)
        case .notes:
            return NotesTool(services: services)
        case .screenshot:
            return ScreenshotTool(settings: services.settings)
        case .todo:
            return TodoTool(services: services)
        case .links:
            return LinksTool(services: services)
        case .volume:
            return VolumeTool(volume: services.volume)
        case .ask:
            return AskTool(services: services)
        case .reminders:
            return RemindersTool(services: services)
        case .voiceMemo:
            return VoiceMemoTool(services: services)
        case .screenRecord:
            return ScreenRecordTool(settings: services.settings)
        case .units:
            return UnitsTool(services: services)
        case .apps:
            return AppLauncherTool(settings: services.settings)
        case .windows:
            return WindowTool()
        case .colorPicker:
            return ColorPickerTool(clipboard: services.clipboard)
        }
    }
}

// MARK: - ScreenshotTool

@MainActor
public struct ScreenshotTool: RingTool {
    public let settings: AppSettings

    public func makeItem() -> RingItem {
        let children: [RingItem] = ScreenCapture.Shot.allCases.map { shot in
            RingItem(
                id: "screenshot.\(shot.rawValue)",
                title: shot.title,
                detail: "Copy to Clipboard",
                icon: .symbol(shot.symbol),
                accentColor: ToolKind.screenshot.accentColor
            ) { _ in
                ScreenCapture.capture(shot, settings: settings)
            }
        }
        return RingItem(
            id: ToolKind.screenshot.rawValue,
            title: ToolKind.screenshot.title,
            detail: "Region • Window • Screen",
            icon: .symbol(ToolKind.screenshot.symbol),
            accentColor: ToolKind.screenshot.accentColor,
            children: children
        ) { _ in
            ScreenCapture.capture(.region, settings: settings)
        }
    }
}

// MARK: - ScreenRecordTool

@MainActor
public struct ScreenRecordTool: RingTool {
    public let settings: AppSettings

    public func makeItem() -> RingItem {
        if ScreenCapture.isRecording {
            return RingItem(
                id: ToolKind.screenRecord.rawValue,
                title: "Stop Recording",
                detail: "Recording Active",
                icon: .symbol("stop.circle.fill"),
                accentColor: .red
            ) { _ in
                ScreenCapture.stopRecording()
            }
        }

        let children: [RingItem] = [
            RingItem(
                id: "screenRecord.silent",
                title: "Record Screen",
                detail: "No Microphone",
                icon: .symbol("video.fill"),
                accentColor: ToolKind.screenRecord.accentColor
            ) { _ in
                ScreenCapture.startRecording(withMic: false, settings: settings)
            },
            RingItem(
                id: "screenRecord.mic",
                title: "Record + Mic",
                detail: "With Audio Narration",
                icon: .symbol("mic.and.signal.meter.fill"),
                accentColor: ToolKind.screenRecord.accentColor
            ) { _ in
                ScreenCapture.startRecording(withMic: true, settings: settings)
            }
        ]

        return RingItem(
            id: ToolKind.screenRecord.rawValue,
            title: ToolKind.screenRecord.title,
            detail: "Video Capture",
            icon: .symbol(ToolKind.screenRecord.symbol),
            accentColor: ToolKind.screenRecord.accentColor,
            children: children
        ) { _ in
            ScreenCapture.startRecording(withMic: false, settings: settings)
        }
    }
}

// MARK: - VolumeTool

@MainActor
public struct VolumeTool: RingTool {
    public let volume: VolumeService

    public func makeItem() -> RingItem {
        let sliderChild = RingItem(
            id: "volume.slider",
            title: "Output Level",
            detail: "\(Int((volume.volume * 100).rounded()))%",
            icon: .symbol("speaker.wave.3.fill"),
            accentColor: ToolKind.volume.accentColor,
            slider: RingSlider(
                value: { volume.volume },
                minSymbol: "speaker.fill",
                maxSymbol: "speaker.wave.3.fill",
                span: .pi * 0.48
            ) { newVal in
                volume.setVolume(newVal)
            }
        )

        let muteChild = RingItem(
            id: "volume.mute",
            title: volume.isMuted ? "Unmute" : "Mute",
            detail: "Toggle Audio",
            icon: .symbol(volume.isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill"),
            accentColor: ToolKind.volume.accentColor
        ) { _ in
            volume.toggleMute()
        }

        return RingItem(
            id: ToolKind.volume.rawValue,
            title: ToolKind.volume.title,
            detail: volume.isMuted ? "Muted" : "\(Int((volume.volume * 100).rounded()))%",
            icon: .symbol(volume.isMuted ? "speaker.slash.fill" : ToolKind.volume.symbol),
            accentColor: ToolKind.volume.accentColor,
            children: [sliderChild, muteChild]
        ) { _ in
            volume.toggleMute()
        }
    }
}

// MARK: - AppLauncherTool

@MainActor
public struct AppLauncherTool: RingTool {
    public let settings: AppSettings

    public func makeItem() -> RingItem {
        let children: [RingItem] = settings.pinnedApps.prefix(7).map { url in
            let name = url.deletingPathExtension().lastPathComponent
            let icon = NSWorkspace.shared.icon(forFile: url.path)
            return RingItem(
                id: "app.\(url.path)",
                title: name,
                detail: "Launch App",
                icon: .image(icon),
                accentColor: ToolKind.apps.accentColor
            ) { _ in
                NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration())
            }
        }

        return RingItem(
            id: ToolKind.apps.rawValue,
            title: ToolKind.apps.title,
            detail: "\(children.count) Pinned",
            icon: .symbol(ToolKind.apps.symbol),
            accentColor: ToolKind.apps.accentColor,
            children: children
        ) { _ in
            if let first = settings.pinnedApps.first {
                NSWorkspace.shared.openApplication(at: first, configuration: NSWorkspace.OpenConfiguration())
            }
        }
    }
}

// MARK: - WindowTool

@MainActor
public struct WindowTool: RingTool {
    private static let radialPlacements: [WindowSnapper.Placement] = [
        .leftHalf,
        .rightHalf,
        .almostMaximize,
        .maximize,
        .center,
        .topLeft,
        .bottomRight,
        .nextDisplay
    ]

    public func makeItem() -> RingItem {
        let children: [RingItem] = Self.radialPlacements.map { placement in
            RingItem(
                id: "window.\(placement.rawValue)",
                title: placement.title,
                detail: "Snap Window",
                icon: .symbol(placement.symbol),
                accentColor: ToolKind.windows.accentColor
            ) { ctx in
                WindowSnapper.snap(placement, app: ctx.frontApp)
            }
        }

        return RingItem(
            id: ToolKind.windows.rawValue,
            title: ToolKind.windows.title,
            detail: "Halves • Quarters • Stage",
            icon: .symbol(ToolKind.windows.symbol),
            accentColor: ToolKind.windows.accentColor,
            children: children
        ) { ctx in
            WindowSnapper.snap(.almostMaximize, app: ctx.frontApp)
        }
    }
}

// MARK: - ColorPickerTool

@MainActor
public struct ColorPickerTool: RingTool {
    public enum Format: String, CaseIterable {
        case hex = "HEX"
        case rgb = "RGB"
        case hsl = "HSL"
        case swiftUI = "SwiftUI"

        public var symbol: String {
            switch self {
            case .hex: return "number.square.fill"
            case .rgb: return "slider.horizontal.below.rectangle"
            case .hsl: return "circle.lefthalf.filled"
            case .swiftUI: return "swift"
            }
        }

        public func format(_ color: NSColor) -> String {
            let srgb = color.usingColorSpace(.sRGB) ?? color
            let r = Int((srgb.redComponent * 255).rounded())
            let g = Int((srgb.greenComponent * 255).rounded())
            let b = Int((srgb.blueComponent * 255).rounded())

            switch self {
            case .hex:
                return String(format: "#%02X%02X%02X", r, g, b)
            case .rgb:
                return "rgb(\(r), \(g), \(b))"
            case .hsl:
                let h = Int((srgb.hueComponent * 360).rounded())
                let s = Int((srgb.saturationComponent * 100).rounded())
                let l = Int((srgb.brightnessComponent * 100).rounded())
                return "hsl(\(h), \(s)%, \(l)%)"
            case .swiftUI:
                return String(
                    format: "Color(red: %.2f, green: %.2f, blue: %.2f)",
                    srgb.redComponent,
                    srgb.greenComponent,
                    srgb.blueComponent
                )
            }
        }
    }

    public let clipboard: ClipboardStore

    public func makeItem() -> RingItem {
        let children: [RingItem] = Format.allCases.map { fmt in
            RingItem(
                id: "colorPicker.\(fmt.rawValue)",
                title: "Copy \(fmt.rawValue)",
                detail: "Eyedropper",
                icon: .symbol(fmt.symbol),
                accentColor: ToolKind.colorPicker.accentColor
            ) { _ in
                Self.sampleColor(format: fmt, clipboard: clipboard)
            }
        }

        return RingItem(
            id: ToolKind.colorPicker.rawValue,
            title: ToolKind.colorPicker.title,
            detail: "HEX • RGB • HSL • SwiftUI",
            icon: .symbol(ToolKind.colorPicker.symbol),
            accentColor: ToolKind.colorPicker.accentColor,
            children: children
        ) { _ in
            Self.sampleColor(format: .hex, clipboard: clipboard)
        }
    }

    private static func sampleColor(format: Format, clipboard: ClipboardStore) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) {
            NSColorSampler().show { picked in
                guard let picked else { return }
                Task { @MainActor in
                    let formatted = format.format(picked)
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(formatted, forType: .string)
                    clipboard.insertText(formatted, sourceApp: "Color Picker")
                    Toast.show("Picked \(formatted)", style: .success)
                }
            }
        }
    }
}
