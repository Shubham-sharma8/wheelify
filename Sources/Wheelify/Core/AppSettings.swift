import AppKit
import Carbon
import Combine
import Foundation
import ServiceManagement
import SwiftUI

// MARK: - RingStyle

public enum RingStyle: String, CaseIterable, Codable, Identifiable {
    case liquidGlass
    case aurora
    case obsidian
    case native
    case studio
    case daylightGlass
    case tinted

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .daylightGlass: return "Helium White"
        case .liquidGlass: return "Apple Frosted Light"
        case .studio: return "Warm Paper"
        case .native: return "System Aqua"
        case .tinted: return "Soft Pastel Tint"
        case .obsidian: return "Carbon Dark"
        case .aurora: return "Slate Dark"
        }
    }

    public var subtitle: String {
        switch self {
        case .daylightGlass: return "Pure white minimal Apple surface with crisp ink & 1px border (Helium style)"
        case .liquidGlass: return "Translucent white macOS glass with subtle specular edge"
        case .studio: return "Soft #F6F6F5 editorial paper canvas with warm charcoal ink"
        case .native: return "Standard macOS Aqua light sheet material"
        case .tinted: return "Minimal white card with a subtle pastel hue wash"
        case .obsidian: return "Matte carbon dark surface with clean white typography"
        case .aurora: return "Cool slate-graphite dark glass with zero neon"
        }
    }

    public var symbol: String {
        switch self {
        case .daylightGlass: return "sun.max"
        case .liquidGlass: return "drop"
        case .studio: return "doc.plaintext"
        case .native: return "macwindow"
        case .tinted: return "paintpalette"
        case .obsidian: return "moon"
        case .aurora: return "circle.lefthalf.filled"
        }
    }

    public var isLightTheme: Bool {
        switch self {
        case .daylightGlass, .liquidGlass, .studio, .native, .tinted:
            return true
        case .obsidian, .aurora:
            return false
        }
    }

    public var colorScheme: ColorScheme {
        isLightTheme ? .light : .dark
    }
}

// MARK: - RingSize

public enum RingSize: String, CaseIterable, Codable, Identifiable {
    case compact
    case regular
    case large

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .compact: return "Compact"
        case .regular: return "Regular"
        case .large: return "Large"
        }
    }

    public var scale: CGFloat {
        switch self {
        case .compact: return 0.875
        case .regular: return 1.0
        case .large: return 1.12
        }
    }
}

// MARK: - ToolKind

public enum ToolKind: String, CaseIterable, Codable, Identifiable {
    case clipboard
    case calculator
    case clock
    case notes
    case screenshot
    case todo
    case links
    case volume
    case ask
    case reminders
    case voiceMemo
    case screenRecord
    case units
    case apps
    case windows
    case colorPicker

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .clipboard: return "Clipboard"
        case .calculator: return "Calculator"
        case .clock: return "Clock"
        case .notes: return "Notes"
        case .screenshot: return "Screenshot"
        case .todo: return "To-Do"
        case .links: return "Links"
        case .volume: return "Volume"
        case .ask: return "Ask AI"
        case .reminders: return "Reminders"
        case .voiceMemo: return "Voice Memo"
        case .screenRecord: return "Screen Record"
        case .units: return "Converter"
        case .apps: return "Apps"
        case .windows: return "Windows"
        case .colorPicker: return "Color Picker"
        }
    }

    public var subtitle: String {
        switch self {
        case .clipboard: return "History, pins, color swatches & text transforms"
        case .calculator: return "Scientific expressions, hex/bin & history"
        case .clock: return "Timer, stopwatch, Pomodoro & alarms"
        case .notes: return "Instant markdown scratchpads & search"
        case .screenshot: return "Capture region, window, or full screen"
        case .todo: return "Quick task checklist with priority tags"
        case .links: return "Saved bookmarks with automatic title fetch"
        case .volume: return "Radial arc audio slider & mute toggle"
        case .ask: return "Claude, OpenAI, Gemini & local Ollama assistant"
        case .reminders: return "Apple Reminders sync & quick scheduling"
        case .voiceMemo: return "Audio recorder with live waveform"
        case .screenRecord: return "Capture video with optional microphone"
        case .units: return "Natural language units & live currency rates"
        case .apps: return "Radial fan-out for pinned applications"
        case .windows: return "Halves, quarters, center & multi-display snap"
        case .colorPicker: return "Eyedropper with HEX, RGB, HSL & SwiftUI"
        }
    }

    public var symbol: String {
        switch self {
        case .clipboard: return "doc.on.clipboard.fill"
        case .calculator: return "function"
        case .clock: return "timer"
        case .notes: return "note.text"
        case .screenshot: return "camera.viewfinder"
        case .todo: return "checklist"
        case .links: return "link"
        case .volume: return "speaker.wave.3.fill"
        case .ask: return "sparkles"
        case .reminders: return "bell.badge.fill"
        case .voiceMemo: return "waveform.circle.fill"
        case .screenRecord: return "record.circle"
        case .units: return "arrow.left.arrow.right.circle.fill"
        case .apps: return "square.grid.2x2.fill"
        case .windows: return "macwindow.on.rectangle"
        case .colorPicker: return "eyedropper.halffull"
        }
    }

    public var accentColor: Color {
        switch self {
        case .clipboard: return Color(red: 0.11, green: 0.11, blue: 0.13)
        case .calculator: return Color(red: 0.14, green: 0.14, blue: 0.16)
        case .clock: return Color(red: 0.16, green: 0.16, blue: 0.18)
        case .notes: return Color(red: 0.12, green: 0.12, blue: 0.14)
        case .screenshot: return Color(red: 0.11, green: 0.11, blue: 0.13)
        case .todo: return Color(red: 0.09, green: 0.52, blue: 0.28)
        case .links: return Color(red: 0.14, green: 0.38, blue: 0.88)
        case .volume: return Color(red: 0.12, green: 0.12, blue: 0.14)
        case .ask: return Color(red: 0.11, green: 0.11, blue: 0.13)
        case .reminders: return Color(red: 0.14, green: 0.14, blue: 0.16)
        case .voiceMemo: return Color(red: 0.78, green: 0.18, blue: 0.22)
        case .screenRecord: return Color(red: 0.78, green: 0.18, blue: 0.22)
        case .units: return Color(red: 0.14, green: 0.38, blue: 0.88)
        case .apps: return Color(red: 0.12, green: 0.12, blue: 0.14)
        case .windows: return Color(red: 0.11, green: 0.11, blue: 0.13)
        case .colorPicker: return Color(red: 0.14, green: 0.14, blue: 0.16)
        }
    }
}

// MARK: - WorkspaceProfile

public enum WorkspaceProfile: String, CaseIterable, Codable, Identifiable {
    case all = "All Tools"
    case developer = "Developer"
    case creator = "Creator"
    case productivity = "Productivity"

    public var id: String { rawValue }

    public var tools: [ToolKind] {
        switch self {
        case .all:
            return ToolKind.allCases
        case .developer:
            return [.clipboard, .calculator, .windows, .colorPicker, .screenshot, .ask, .notes, .links, .units, .todo]
        case .creator:
            return [.colorPicker, .screenshot, .screenRecord, .voiceMemo, .volume, .apps, .notes, .clipboard]
        case .productivity:
            return [.todo, .reminders, .clock, .notes, .clipboard, .ask, .links, .calculator, .windows]
        }
    }
}

// MARK: - MouseButtonTrigger

public enum MouseButtonTrigger: String, CaseIterable, Codable, Identifiable {
    case off
    case middle
    case back
    case forward

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .off: return "Off"
        case .middle: return "Middle Click (Wheel)"
        case .back: return "Side Button 4 (Back)"
        case .forward: return "Side Button 5 (Forward)"
        }
    }

    public var buttonNumber: Int64? {
        switch self {
        case .off: return nil
        case .middle: return 2
        case .back: return 3
        case .forward: return 4
        }
    }
}

// MARK: - ClipboardRetention

public enum ClipboardRetention: String, CaseIterable, Codable, Identifiable {
    case hour
    case day
    case week
    case month
    case forever

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .hour: return "1 Hour"
        case .day: return "24 Hours"
        case .week: return "7 Days"
        case .month: return "30 Days"
        case .forever: return "Forever"
        }
    }

    public var seconds: TimeInterval? {
        switch self {
        case .hour: return 3600
        case .day: return 86_400
        case .week: return 604_800
        case .month: return 2_592_000
        case .forever: return nil
        }
    }
}

// MARK: - Assistant Providers & Models

public enum AssistantProvider: String, CaseIterable, Codable, Identifiable {
    case claude
    case openai
    case gemini
    case ollama

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .claude: return "Anthropic Claude"
        case .openai: return "OpenAI"
        case .gemini: return "Google Gemini"
        case .ollama: return "Ollama (Local)"
        }
    }

    public var keychainAccount: String {
        "apiKey.\(rawValue)"
    }
}

public enum ClaudeModel: String, CaseIterable, Codable, Identifiable {
    case opus55 = "claude-opus-5-5"
    case sonnet55 = "claude-sonnet-5-5"
    case fable52 = "claude-fable-5-2"
    case haiku55 = "claude-haiku-5-5"
    case fable51 = "claude-fable-5-1"
    case opus5 = "claude-opus-5"
    case sonnet5 = "claude-sonnet-5"
    case opus48 = "claude-opus-4-8"

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .opus55: return "Claude Opus 5.5 (Flagship Daily Driver)"
        case .sonnet55: return "Claude Sonnet 5.5 (Fast & Intelligent)"
        case .fable52: return "Claude Fable 5.2 (Deep Reasoning & Agents)"
        case .haiku55: return "Claude Haiku 5.5 (Ultra-Fast 1M)"
        case .fable51: return "Claude Fable 5.1"
        case .opus5: return "Claude Opus 5"
        case .sonnet5: return "Claude Sonnet 5"
        case .opus48: return "Claude Opus 4.8"
        }
    }

    public var shortLabel: String {
        switch self {
        case .opus55: return "Opus 5.5"
        case .sonnet55: return "Sonnet 5.5"
        case .fable52: return "Fable 5.2"
        case .haiku55: return "Haiku 5.5"
        case .fable51: return "Fable 5.1"
        case .opus5: return "Opus 5"
        case .sonnet5: return "Sonnet 5"
        case .opus48: return "Opus 4.8"
        }
    }
}

public enum OpenAIModel: String, CaseIterable, Codable, Identifiable {
    case gpt6Astra = "gpt-6-astra"
    case gpt6AstraPro = "gpt-6-astra-pro"
    case gpt61Sol = "gpt-6.1-sol"
    case gpt61SolPro = "gpt-6.1-sol-pro"
    case gpt61Terra = "gpt-6.1-terra"
    case gpt61TerraPro = "gpt-6.1-terra-pro"
    case gpt6Luna = "gpt-6-luna"
    case gpt56Luna = "gpt-5.6-luna"

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .gpt6Astra: return "GPT-6 Astra (Flagship)"
        case .gpt6AstraPro: return "GPT-6 Astra Pro (Max Reasoning)"
        case .gpt61Sol: return "GPT-6.1 Sol (Coding & Agents)"
        case .gpt61SolPro: return "GPT-6.1 Sol Pro (Deep Reasoning)"
        case .gpt61Terra: return "GPT-6.1 Terra (Balanced & Vision)"
        case .gpt61TerraPro: return "GPT-6.1 Terra Pro"
        case .gpt6Luna: return "GPT-6 Luna (Fast & Efficient)"
        case .gpt56Luna: return "GPT-5.6 Luna"
        }
    }

    public var shortLabel: String {
        switch self {
        case .gpt6Astra: return "GPT-6 Astra"
        case .gpt6AstraPro: return "GPT-6 Astra Pro"
        case .gpt61Sol: return "GPT-6.1 Sol"
        case .gpt61SolPro: return "GPT-6.1 Sol Pro"
        case .gpt61Terra: return "GPT-6.1 Terra"
        case .gpt61TerraPro: return "GPT-6.1 Terra Pro"
        case .gpt6Luna: return "GPT-6 Luna"
        case .gpt56Luna: return "GPT-5.6 Luna"
        }
    }
}

public enum GeminiModel: String, CaseIterable, Codable, Identifiable {
    case gemini4Argon = "gemini-4-argon"
    case gemini38Flash = "gemini-3.8-flash"
    case gemini37Flash = "gemini-3.7-flash"
    case gemini36Flash = "gemini-3.6-flash"
    case gemini35Flash = "gemini-3.5-flash"
    case gemini35FlashLite = "gemini-3.5-flash-lite"

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .gemini4Argon: return "Gemini 4 Argon (Flagship Reasoning)"
        case .gemini38Flash: return "Gemini 3.8 Flash (Fast Intelligent)"
        case .gemini37Flash: return "Gemini 3.7 Flash"
        case .gemini36Flash: return "Gemini 3.6 Flash"
        case .gemini35Flash: return "Gemini 3.5 Flash"
        case .gemini35FlashLite: return "Gemini 3.5 Flash Lite (Ultra-Fast)"
        }
    }

    public var shortLabel: String {
        switch self {
        case .gemini4Argon: return "Gemini 4 Argon"
        case .gemini38Flash: return "Gemini 3.8 Flash"
        case .gemini37Flash: return "Gemini 3.7 Flash"
        case .gemini36Flash: return "Gemini 3.6 Flash"
        case .gemini35Flash: return "Gemini 3.5 Flash"
        case .gemini35FlashLite: return "Gemini 3.5 Lite"
        }
    }
}

public enum OllamaPresetModel: String, CaseIterable, Identifiable {
    case qwen35 = "qwen3.5"
    case gemma4 = "gemma4"
    case gptOss = "gpt-oss:20b"
    case qwen3Coder = "qwen3-coder:30b"
    case deepseekR1 = "deepseek-r1:8b"
    case kimiK31Pro = "kimi-k3.1-pro"
    case minimaxM31Flash = "minimax-m3.1-flash"
    case mimoV26 = "mimo-v2.6"

    public var id: String { rawValue }
}

// MARK: - KeyCombo

public struct KeyCombo: Codable, Equatable {
    public var keyCode: UInt32
    public var modifiers: UInt32

    public static let defaultRing = KeyCombo(
        keyCode: UInt32(kVK_Space),
        modifiers: UInt32(optionKey)
    )

    public init(keyCode: UInt32, modifiers: UInt32) {
        self.keyCode = keyCode
        self.modifiers = modifiers
    }

    public var displayParts: [String] {
        var parts: [String] = []
        if modifiers & UInt32(controlKey) != 0 { parts.append("⌃") }
        if modifiers & UInt32(optionKey) != 0 { parts.append("⌥") }
        if modifiers & UInt32(shiftKey) != 0 { parts.append("⇧") }
        if modifiers & UInt32(cmdKey) != 0 { parts.append("⌘") }
        parts.append(keyName)
        return parts
    }

    public var displayString: String {
        displayParts.joined(separator: " ")
    }

    public var keyName: String {
        switch Int(keyCode) {
        case kVK_Space: return "Space"
        case kVK_Return: return "Return"
        case kVK_Tab: return "Tab"
        case kVK_Escape: return "Esc"
        case kVK_Delete: return "Delete"
        case kVK_UpArrow: return "↑"
        case kVK_DownArrow: return "↓"
        case kVK_LeftArrow: return "←"
        case kVK_RightArrow: return "→"
        case kVK_ANSI_A: return "A"
        case kVK_ANSI_B: return "B"
        case kVK_ANSI_C: return "C"
        case kVK_ANSI_D: return "D"
        case kVK_ANSI_E: return "E"
        case kVK_ANSI_F: return "F"
        case kVK_ANSI_G: return "G"
        case kVK_ANSI_H: return "H"
        case kVK_ANSI_I: return "I"
        case kVK_ANSI_J: return "J"
        case kVK_ANSI_K: return "K"
        case kVK_ANSI_L: return "L"
        case kVK_ANSI_M: return "M"
        case kVK_ANSI_N: return "N"
        case kVK_ANSI_O: return "O"
        case kVK_ANSI_P: return "P"
        case kVK_ANSI_Q: return "Q"
        case kVK_ANSI_R: return "R"
        case kVK_ANSI_S: return "S"
        case kVK_ANSI_T: return "T"
        case kVK_ANSI_U: return "U"
        case kVK_ANSI_V: return "V"
        case kVK_ANSI_W: return "W"
        case kVK_ANSI_X: return "X"
        case kVK_ANSI_Y: return "Y"
        case kVK_ANSI_Z: return "Z"
        case kVK_ANSI_0: return "0"
        case kVK_ANSI_1: return "1"
        case kVK_ANSI_2: return "2"
        case kVK_ANSI_3: return "3"
        case kVK_ANSI_4: return "4"
        case kVK_ANSI_5: return "5"
        case kVK_ANSI_6: return "6"
        case kVK_ANSI_7: return "7"
        case kVK_ANSI_8: return "8"
        case kVK_ANSI_9: return "9"
        case kVK_ANSI_Slash: return "/"
        case kVK_ANSI_Grave: return "`"
        default: return "Key \(keyCode)"
        }
    }
}

// MARK: - AppSettings

@MainActor
public final class AppSettings: ObservableObject {
    private let defaults: UserDefaults

    @Published public var keyCombo: KeyCombo {
        didSet { saveCodable(keyCombo, forKey: "keyCombo") }
    }
    @Published public var clipboardKeyCombo: KeyCombo? {
        didSet { saveCodable(clipboardKeyCombo, forKey: "clipboardKeyCombo") }
    }
    @Published public var notesKeyCombo: KeyCombo? {
        didSet { saveCodable(notesKeyCombo, forKey: "notesKeyCombo") }
    }
    @Published public var mouseTrigger: MouseButtonTrigger {
        didSet { defaults.set(mouseTrigger.rawValue, forKey: "mouseTrigger") }
    }
    @Published public var ringStyle: RingStyle {
        didSet {
            defaults.set(ringStyle.rawValue, forKey: "ringStyle")
            defaults.set(ringStyle.rawValue, forKey: "ringStyleV2")
            defaults.set(ringStyle.rawValue, forKey: "ringStyleV3")
        }
    }
    @Published public var ringTintHue: Double {
        didSet { defaults.set(ringTintHue, forKey: "ringTintHue") }
    }
    @Published public var ringSize: RingSize {
        didSet { defaults.set(ringSize.rawValue, forKey: "ringSize") }
    }
    @Published public var ringCapacity: Int {
        didSet { defaults.set(ringCapacity, forKey: "ringCapacity") }
    }
    @Published public var hapticsEnabled: Bool {
        didSet { defaults.set(hapticsEnabled, forKey: "hapticsEnabled") }
    }
    @Published public var showShortcutNumbers: Bool {
        didSet { defaults.set(showShortcutNumbers, forKey: "showShortcutNumbers") }
    }
    @Published public var showsTelemetryTicks: Bool {
        didSet {
            defaults.set(showsTelemetryTicks, forKey: "showsTelemetryTicks")
            defaults.set(showsTelemetryTicks, forKey: "showsTelemetryTicksV3")
        }
    }
    @Published public var enablesInlineCommandBar: Bool {
        didSet { defaults.set(enablesInlineCommandBar, forKey: "enablesInlineCommandBar") }
    }
    @Published public var showCenterNowPlaying: Bool {
        didSet { defaults.set(showCenterNowPlaying, forKey: "showCenterNowPlaying") }
    }
    @Published public var enabledTools: [ToolKind] {
        didSet { saveCodable(enabledTools, forKey: "enabledTools") }
    }
    @Published public var pinnedApps: [URL] {
        didSet {
            let paths = pinnedApps.map(\.path)
            defaults.set(paths, forKey: "pinnedApps")
        }
    }
    @Published public var saveScreenshotsToFile: Bool {
        didSet { defaults.set(saveScreenshotsToFile, forKey: "saveScreenshotsToFile") }
    }
    @Published public var captureFolder: URL {
        didSet { defaults.set(captureFolder.path, forKey: "captureFolder") }
    }
    @Published public var clipboardPaused: Bool {
        didSet { defaults.set(clipboardPaused, forKey: "clipboardPaused") }
    }
    @Published public var clipboardRetention: ClipboardRetention {
        didSet { defaults.set(clipboardRetention.rawValue, forKey: "clipboardRetention") }
    }
    @Published public var clipboardIgnoredApps: [String] {
        didSet { defaults.set(clipboardIgnoredApps, forKey: "clipboardIgnoredApps") }
    }
    @Published public var assistantProvider: AssistantProvider {
        didSet { defaults.set(assistantProvider.rawValue, forKey: "assistantProvider") }
    }
    @Published public var claudeModel: ClaudeModel {
        didSet { defaults.set(claudeModel.rawValue, forKey: "claudeModel") }
    }
    @Published public var openAIModel: OpenAIModel {
        didSet { defaults.set(openAIModel.rawValue, forKey: "openAIModel") }
    }
    @Published public var geminiModel: GeminiModel {
        didSet { defaults.set(geminiModel.rawValue, forKey: "geminiModel") }
    }
    @Published public var ollamaModel: String {
        didSet { defaults.set(ollamaModel, forKey: "ollamaModel") }
    }
    @Published public var ollamaEndpoint: String {
        didSet { defaults.set(ollamaEndpoint, forKey: "ollamaEndpoint") }
    }
    @Published public var launchAtLogin: Bool {
        didSet {
            defaults.set(launchAtLogin, forKey: "launchAtLogin")
            updateLoginItem(launchAtLogin)
        }
    }

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.keyCombo = Self.loadCodable(KeyCombo.self, from: defaults, forKey: "keyCombo") ?? .defaultRing
        self.clipboardKeyCombo = Self.loadCodable(KeyCombo.self, from: defaults, forKey: "clipboardKeyCombo")
        self.notesKeyCombo = Self.loadCodable(KeyCombo.self, from: defaults, forKey: "notesKeyCombo")
        self.mouseTrigger = MouseButtonTrigger(rawValue: defaults.string(forKey: "mouseTrigger") ?? "") ?? .middle
        self.ringStyle = RingStyle(rawValue: defaults.string(forKey: "ringStyleV3") ?? "") ?? .daylightGlass
        self.ringTintHue = defaults.object(forKey: "ringTintHue") as? Double ?? 0.56
        self.ringSize = RingSize(rawValue: defaults.string(forKey: "ringSize") ?? "") ?? .regular
        let savedCap = defaults.integer(forKey: "ringCapacity")
        self.ringCapacity = (savedCap >= 4 && savedCap <= 12) ? savedCap : 8
        self.hapticsEnabled = defaults.object(forKey: "hapticsEnabled") as? Bool ?? true
        self.showShortcutNumbers = defaults.object(forKey: "showShortcutNumbers") as? Bool ?? true
        self.showsTelemetryTicks = defaults.object(forKey: "showsTelemetryTicksV3") as? Bool ?? false
        self.enablesInlineCommandBar = defaults.object(forKey: "enablesInlineCommandBar") as? Bool ?? true
        self.showCenterNowPlaying = defaults.object(forKey: "showCenterNowPlaying") as? Bool ?? true
        self.enabledTools = Self.loadCodable([ToolKind].self, from: defaults, forKey: "enabledTools") ?? ToolKind.allCases

        if let savedPaths = defaults.stringArray(forKey: "pinnedApps") {
            self.pinnedApps = savedPaths.map { URL(fileURLWithPath: $0) }
        } else {
            self.pinnedApps = Self.defaultPinnedApps()
        }

        self.saveScreenshotsToFile = defaults.object(forKey: "saveScreenshotsToFile") as? Bool ?? false
        if let folderPath = defaults.string(forKey: "captureFolder") {
            self.captureFolder = URL(fileURLWithPath: folderPath)
        } else {
            self.captureFolder = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Desktop")
        }

        self.clipboardPaused = defaults.object(forKey: "clipboardPaused") as? Bool ?? false
        self.clipboardRetention = ClipboardRetention(rawValue: defaults.string(forKey: "clipboardRetention") ?? "") ?? .week
        self.clipboardIgnoredApps = defaults.stringArray(forKey: "clipboardIgnoredApps") ?? [
            "com.1password.1password",
            "com.agilebits.onepassword7",
            "com.bitwarden.desktop",
            "com.apple.keychainaccess"
        ]
        self.assistantProvider = AssistantProvider(rawValue: defaults.string(forKey: "assistantProvider") ?? "") ?? .claude
        self.claudeModel = ClaudeModel(rawValue: defaults.string(forKey: "claudeModel") ?? "") ?? .opus55
        self.openAIModel = OpenAIModel(rawValue: defaults.string(forKey: "openAIModel") ?? "") ?? .gpt61Sol
        self.geminiModel = GeminiModel(rawValue: defaults.string(forKey: "geminiModel") ?? "") ?? .gemini4Argon
        let savedOllama = defaults.string(forKey: "ollamaModel") ?? "qwen3.5"
        self.ollamaModel = (savedOllama == "llama3.2" || savedOllama == "llama3.3") ? "qwen3.5" : savedOllama
        self.ollamaEndpoint = defaults.string(forKey: "ollamaEndpoint") ?? "http://localhost:11434"
        self.launchAtLogin = defaults.object(forKey: "launchAtLogin") as? Bool ?? false
    }

    public var activeModelDisplayName: String {
        switch assistantProvider {
        case .claude:
            return claudeModel.shortLabel
        case .openai:
            return openAIModel.shortLabel
        case .gemini:
            return geminiModel.shortLabel
        case .ollama:
            return "Ollama (\(ollamaModel))"
        }
    }

    public func isEnabled(_ kind: ToolKind) -> Bool {
        enabledTools.contains(kind)
    }

    public func setEnabled(_ kind: ToolKind, _ enabled: Bool) {
        if enabled {
            if !enabledTools.contains(kind) {
                enabledTools = enabledTools + [kind]
            }
        } else {
            enabledTools = enabledTools.filter { $0 != kind }
        }
    }

    public func moveTools(from source: IndexSet, to destination: Int) {
        var copy = enabledTools
        copy.move(fromOffsets: source, toOffset: destination)
        enabledTools = copy
    }

    public func applyProfile(_ profile: WorkspaceProfile) {
        enabledTools = profile.tools
    }

    public static func defaultPinnedApps() -> [URL] {
        let candidates = [
            "/System/Applications/Utilities/Terminal.app",
            "/Applications/Safari.app",
            "/System/Applications/Notes.app",
            "/System/Applications/Calendar.app",
            "/System/Applications/Music.app",
            "/System/Applications/System Settings.app"
        ]
        return candidates
            .map { URL(fileURLWithPath: $0) }
            .filter { FileManager.default.fileExists(atPath: $0.path) }
    }

    private func saveCodable<T: Encodable>(_ value: T?, forKey key: String) {
        guard let value else {
            defaults.removeObject(forKey: key)
            return
        }
        if let data = try? JSONEncoder().encode(value) {
            defaults.set(data, forKey: key)
        }
    }

    private static func loadCodable<T: Decodable>(_ type: T.Type, from defaults: UserDefaults, forKey key: String) -> T? {
        guard let data = defaults.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }

    private func updateLoginItem(_ enabled: Bool) {
        if #available(macOS 13.0, *) {
            do {
                if enabled {
                    try SMAppService.mainApp.register()
                } else {
                    try SMAppService.mainApp.unregister()
                }
            } catch {
                // Ignore in unsigned/dev environment
            }
        }
    }
}
