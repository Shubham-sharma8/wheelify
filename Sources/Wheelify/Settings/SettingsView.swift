import AppKit
import ApplicationServices
import Carbon
import SwiftUI

public enum SettingsSection: String, CaseIterable, Identifiable {
    case general = "General & Triggers"
    case appearance = "Wheel Design"
    case tools = "Radial Tools"
    case assistant = "AI Assistant"
    case about = "About Wheelify"

    public var id: String { rawValue }

    public var symbol: String {
        switch self {
        case .general: return "command.circle.fill"
        case .appearance: return "sparkles.rectangle.stack.fill"
        case .tools: return "circle.grid.cross.fill"
        case .assistant: return "brain.head.profile"
        case .about: return "info.circle.fill"
        }
    }
}

public struct SettingsView: View {
    @ObservedObject public var settings: AppSettings
    @ObservedObject public var services: Services
    public var onSummonWheel: () -> Void

    @State private var selectedSection: SettingsSection = .general
    @State private var claudeKey: String = ""
    @State private var openAIKey: String = ""
    @State private var geminiKey: String = ""

    public init(
        settings: AppSettings,
        services: Services,
        onSummonWheel: @escaping () -> Void = {}
    ) {
        self.settings = settings
        self.services = services
        self.onSummonWheel = onSummonWheel
    }

    public var body: some View {
        NavigationSplitView {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 10) {
                    WheelifyLogoView(size: 34)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("wheelify")
                            .font(.system(size: 16, weight: .bold))
                        Text("v2.0 • open source (MIT)")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.top, 10)

                List(SettingsSection.allCases, selection: $selectedSection) { section in
                    Label(section.rawValue, systemImage: section.symbol)
                        .font(.system(size: 13, weight: .medium))
                        .tag(section)
                }
                .listStyle(.sidebar)

                Button {
                    onSummonWheel()
                } label: {
                    HStack {
                        Image(systemName: "circle.hexagongrid")
                        Text("Test Wheel Now")
                            .font(.system(size: 12.5, weight: .semibold))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                }
                .buttonStyle(.borderedProminent)
                .tint(Color(red: 0.08, green: 0.08, blue: 0.09))
                .padding(12)
            }
            .navigationSplitViewColumnWidth(min: 195, ideal: 205, max: 220)
        } detail: {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    switch selectedSection {
                    case .general:
                        generalPane
                    case .appearance:
                        appearancePane
                    case .tools:
                        toolsPane
                    case .assistant:
                        assistantPane
                    case .about:
                        aboutPane
                    }
                }
                .padding(24)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .frame(width: 740, height: 520)
        .onAppear {
            claudeKey = services.assistant.apiKey(for: .claude)
            openAIKey = services.assistant.apiKey(for: .openai)
            geminiKey = services.assistant.apiKey(for: .gemini)
        }
    }

    // MARK: - General & Triggers

    private var generalPane: some View {
        VStack(alignment: .leading, spacing: 18) {
            sectionTitle("Triggers & Shortcuts", subtitle: "Summon the radial wheel from anywhere using keyboard or mouse.")

            settingsCard {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Summon Radial Wheel")
                            .font(.system(size: 13.5, weight: .semibold))
                        Text("Hold to flick-and-release, or tap quickly for sticky mode")
                            .font(.system(size: 11.5))
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    KeyRecorderButton(combo: Binding(
                        get: { settings.keyCombo },
                        set: { if let c = $0 { settings.keyCombo = c } }
                    ), allowClear: false)
                }

                Divider()

                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Mouse Button Trigger")
                            .font(.system(size: 13.5, weight: .semibold))
                        Text("Open wheel directly under cursor with middle or side click")
                            .font(.system(size: 11.5))
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Picker("", selection: $settings.mouseTrigger) {
                        ForEach(MouseButtonTrigger.allCases) { m in
                            Text(m.label).tag(m)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 190)
                }

                Divider()

                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Direct Clipboard Shortcut")
                            .font(.system(size: 13.5, weight: .semibold))
                        Text("Open the Clipboard Manager directly")
                            .font(.system(size: 11.5))
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    KeyRecorderButton(combo: $settings.clipboardKeyCombo, allowClear: true)
                }

                Divider()

                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Direct Notes Shortcut")
                            .font(.system(size: 13.5, weight: .semibold))
                        Text("Open the Scratchpad & Notes panel directly")
                            .font(.system(size: 11.5))
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    KeyRecorderButton(combo: $settings.notesKeyCombo, allowClear: true)
                }
            }

            sectionTitle("System & Clipboard Privacy", subtitle: "Startup behavior and clipboard history retention.")

            settingsCard {
                Toggle("Launch Wheelify at Login", isOn: $settings.launchAtLogin)
                Divider()
                Toggle("Inline Radial Search & Math/Unit Bar (type while wheel is open)", isOn: $settings.enablesInlineCommandBar)
                Divider()
                Toggle("Pause Clipboard History Capture", isOn: $settings.clipboardPaused)
                Divider()
                HStack {
                    Text("Clipboard History Retention")
                    Spacer()
                    Picker("", selection: $settings.clipboardRetention) {
                        ForEach(ClipboardRetention.allCases) { r in
                            Text(r.label).tag(r)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 140)
                }
                Divider()
                Toggle("Also Save Screenshots to Disk Folder", isOn: $settings.saveScreenshotsToFile)
            }
        }
    }

    // MARK: - Appearance & Wheel Design

    private var appearancePane: some View {
        VStack(alignment: .leading, spacing: 18) {
            sectionTitle("Wheel Theme & Visuals", subtitle: "Customize the glass shader, size, capacity, and telemetry accents.")

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(RingStyle.allCases) { style in
                    let isSelected = settings.ringStyle == style
                    HStack(spacing: 12) {
                        Image(systemName: style.symbol)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(isSelected ? Color.primary : .secondary)
                            .frame(width: 24)

                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                Text(style.label)
                                    .font(.system(size: 13, weight: .semibold))
                                if isSelected {
                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.system(size: 11))
                                        .foregroundStyle(Color.primary)
                                }
                            }
                            Text(style.subtitle)
                                .font(.system(size: 10.5))
                                .foregroundStyle(.secondary)
                                .lineLimit(2)
                        }
                        Spacer()
                    }
                    .padding(12)
                    .background(
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .fill(isSelected ? Color.primary.opacity(0.09) : Color.primary.opacity(0.035))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .strokeBorder(isSelected ? Color.primary.opacity(0.32) : Color.primary.opacity(0.08), lineWidth: 1)
                    )
                    .contentShape(Rectangle())
                    .onTapGesture {
                        settings.ringStyle = style
                    }
                }
            }

            if settings.ringStyle == .tinted {
                settingsCard {
                    HStack {
                        Text("Custom Accent Hue")
                        Slider(value: $settings.ringTintHue, in: 0...1)
                        Circle()
                            .fill(Color(hue: settings.ringTintHue, saturation: 0.75, brightness: 0.95))
                            .frame(width: 20, height: 20)
                    }
                }
            }

            settingsCard {
                HStack {
                    Text("Wheel Scale Size")
                    Spacer()
                    Picker("", selection: $settings.ringSize) {
                        ForEach(RingSize.allCases) { sz in
                            Text(sz.label).tag(sz)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 220)
                }

                Divider()

                HStack {
                    Text("Tools Per Ring Page (\(settings.ringCapacity))")
                    Spacer()
                    Stepper("", value: $settings.ringCapacity, in: 6...12)
                        .labelsHidden()
                }

                Divider()

                Toggle("Show Precision Telemetry Degree Ticks", isOn: $settings.showsTelemetryTicks)
                Divider()
                Toggle("Show Keyboard Shortcut Numbers (1–9)", isOn: $settings.showShortcutNumbers)
                Divider()
                Toggle("Trackpad Haptic Feedback", isOn: $settings.hapticsEnabled)
                Divider()
                Toggle("Show Apple Music / Spotify Controls in Center Hub", isOn: $settings.showCenterNowPlaying)
            }
        }
    }

    // MARK: - Radial Tools & Profiles

    private var toolsPane: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                sectionTitle("Radial Tools & Profiles", subtitle: "Enable, disable, or apply workspace presets.")
                Spacer()
                Menu("Apply Workspace Preset") {
                    ForEach(WorkspaceProfile.allCases) { profile in
                        Button(profile.rawValue) {
                            settings.applyProfile(profile)
                        }
                    }
                }
                .controlSize(.small)
            }

            settingsCard {
                ForEach(ToolKind.allCases) { kind in
                    HStack(spacing: 12) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .fill(kind.accentColor.opacity(0.18))
                                .frame(width: 28, height: 28)
                            Image(systemName: kind.symbol)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(kind.accentColor)
                        }

                        VStack(alignment: .leading, spacing: 1) {
                            Text(kind.title)
                                .font(.system(size: 13, weight: .semibold))
                            Text(kind.subtitle)
                                .font(.system(size: 11))
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        Toggle(
                            "",
                            isOn: Binding(
                                get: { settings.isEnabled(kind) },
                                set: { settings.setEnabled(kind, $0) }
                            )
                        )
                        .toggleStyle(.switch)
                        .labelsHidden()
                    }
                    .padding(.vertical, 3)
                }
            }
        }
    }

    // MARK: - AI Assistant

    private var assistantPane: some View {
        VStack(alignment: .leading, spacing: 18) {
            sectionTitle("AI Assistant Providers", subtitle: "Connect Anthropic Claude, OpenAI, Google Gemini, or local Ollama.")

            settingsCard {
                HStack {
                    Text("Default Provider")
                        .font(.system(size: 13.5, weight: .semibold))
                    Spacer()
                    Picker("", selection: $settings.assistantProvider) {
                        ForEach(AssistantProvider.allCases) { p in
                            Text(p.label).tag(p)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 200)
                }

                Divider()

                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Anthropic Claude API Key")
                            .font(.system(size: 12.5, weight: .semibold))
                        Spacer()
                        Picker("", selection: $settings.claudeModel) {
                            ForEach(ClaudeModel.allCases) { m in
                                Text(m.label).tag(m)
                            }
                        }
                        .labelsHidden()
                        .frame(width: 245)
                        .controlSize(.small)
                    }
                    SecureField("sk-ant-…", text: $claudeKey)
                        .textFieldStyle(.roundedBorder)
                        .onChange(of: claudeKey) {
                            services.assistant.setAPIKey(claudeKey, for: .claude)
                        }
                }

                Divider()

                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("OpenAI API Key")
                            .font(.system(size: 12.5, weight: .semibold))
                        Spacer()
                        Picker("", selection: $settings.openAIModel) {
                            ForEach(OpenAIModel.allCases) { m in
                                Text(m.label).tag(m)
                            }
                        }
                        .labelsHidden()
                        .frame(width: 245)
                        .controlSize(.small)
                    }
                    SecureField("sk-…", text: $openAIKey)
                        .textFieldStyle(.roundedBorder)
                        .onChange(of: openAIKey) {
                            services.assistant.setAPIKey(openAIKey, for: .openai)
                        }
                }

                Divider()

                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Google Gemini API Key")
                            .font(.system(size: 12.5, weight: .semibold))
                        Spacer()
                        Picker("", selection: $settings.geminiModel) {
                            ForEach(GeminiModel.allCases) { m in
                                Text(m.label).tag(m)
                            }
                        }
                        .labelsHidden()
                        .frame(width: 245)
                        .controlSize(.small)
                    }
                    SecureField("AIza…", text: $geminiKey)
                        .textFieldStyle(.roundedBorder)
                        .onChange(of: geminiKey) {
                            services.assistant.setAPIKey(geminiKey, for: .gemini)
                        }
                }

                Divider()

                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Local Ollama Endpoint & Model")
                            .font(.system(size: 12.5, weight: .semibold))
                        Spacer()
                        Menu("Preset Models") {
                            ForEach(OllamaPresetModel.allCases) { preset in
                                Button(preset.rawValue) {
                                    settings.ollamaModel = preset.rawValue
                                }
                            }
                        }
                        .controlSize(.small)
                    }
                    HStack {
                        TextField("http://localhost:11434", text: $settings.ollamaEndpoint)
                            .textFieldStyle(.roundedBorder)
                        TextField("qwen3.5", text: $settings.ollamaModel)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 150)
                    }
                }
            }
        }
    }

    // MARK: - About

    private var aboutPane: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 16) {
                WheelifyLogoView(size: 64)
                VStack(alignment: .leading, spacing: 4) {
                    Text("wheelify")
                        .font(.system(size: 22, weight: .bold))
                    Text("Version 2.0.0 (Build 20) • Minimal Radial Workspace for macOS")
                        .font(.system(size: 12.5))
                        .foregroundStyle(.secondary)
                    Text("100% Open Source (MIT) • Cogify Suite")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Color.primary.opacity(0.75))
                }
            }
            .padding(.top, 8)

            settingsCard {
                Text("Wheelify brings 16 instant radial utilities, a live inline math & unit command bar, scientific calculator, smart clipboard transforms, and multi-provider AI straight to your cursor — in a clean, distraction-free Apple interface.")
                    .font(.system(size: 12.5))
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func sectionTitle(_ title: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 18, weight: .bold))
            Text(subtitle)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
        }
    }

    private func settingsCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            content()
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.primary.opacity(0.05))
        )
    }
}

// MARK: - KeyRecorderButton

public struct KeyRecorderButton: View {
    @Binding public var combo: KeyCombo?
    public var allowClear: Bool

    @State private var isRecording = false
    @State private var monitor: Any?

    public init(combo: Binding<KeyCombo?>, allowClear: Bool = true) {
        self._combo = combo
        self.allowClear = allowClear
    }

    public var body: some View {
        HStack(spacing: 6) {
            Button {
                toggleRecording()
            } label: {
                if isRecording {
                    Text("Press shortcut…")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(Color.primary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                } else if let combo {
                    ShortcutCaps(parts: combo.displayParts)
                } else {
                    Text("Record Shortcut")
                        .font(.system(size: 11.5))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                }
            }
            .buttonStyle(.bordered)

            if allowClear, combo != nil {
                Button {
                    combo = nil
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
        }
        .onDisappear {
            stopRecording()
        }
    }

    private func toggleRecording() {
        if isRecording {
            stopRecording()
        } else {
            isRecording = true
            monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
                if Int(event.keyCode) == kVK_Escape {
                    stopRecording()
                    return nil
                }
                var carbonMods: UInt32 = 0
                if event.modifierFlags.contains(.command) { carbonMods |= UInt32(cmdKey) }
                if event.modifierFlags.contains(.option) { carbonMods |= UInt32(optionKey) }
                if event.modifierFlags.contains(.control) { carbonMods |= UInt32(controlKey) }
                if event.modifierFlags.contains(.shift) { carbonMods |= UInt32(shiftKey) }

                guard carbonMods != 0 else { return nil }
                combo = KeyCombo(keyCode: UInt32(event.keyCode), modifiers: carbonMods)
                stopRecording()
                return nil
            }
        }
    }

    private func stopRecording() {
        isRecording = false
        if let monitor {
            NSEvent.removeMonitor(monitor)
            self.monitor = nil
        }
    }
}

// MARK: - WelcomeView

public struct WelcomeView: View {
    @ObservedObject public var settings: AppSettings
    public let onTestWheel: () -> Void
    public let onFinish: () -> Void

    @State private var axTrusted: Bool = AXIsProcessTrusted()

    public init(
        settings: AppSettings,
        onTestWheel: @escaping () -> Void,
        onFinish: @escaping () -> Void
    ) {
        self.settings = settings
        self.onTestWheel = onTestWheel
        self.onFinish = onFinish
    }

    public var body: some View {
        VStack(spacing: 22) {
            VStack(spacing: 10) {
                WheelifyLogoView(size: 68)
                Text("meet wheelify.")
                    .font(.system(size: 24, weight: .bold))
                Text("16 macOS tools, live math & unit conversion, and frontier AI — right under your cursor.")
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 380)
            }
            .padding(.top, 10)

            VStack(spacing: 12) {
                HStack {
                    Label("Summon Shortcut", systemImage: "keyboard")
                        .font(.system(size: 13, weight: .semibold))
                    Spacer()
                    ShortcutCaps(parts: settings.keyCombo.displayParts)
                }
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 10).fill(Color.primary.opacity(0.045)))

                HStack {
                    Label("Accessibility (Window Snap & Mouse Trigger)", systemImage: "hand.raised.fill")
                        .font(.system(size: 13, weight: .semibold))
                    Spacer()
                    if axTrusted {
                        Label("Granted", systemImage: "checkmark.circle.fill")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Color(red: 0.09, green: 0.52, blue: 0.28))
                    } else {
                        Button("Grant Access") {
                            let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
                            axTrusted = AXIsProcessTrustedWithOptions(opts)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                }
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 10).fill(Color.primary.opacity(0.045)))
            }

            HStack(spacing: 12) {
                Button("Summon Wheel Preview") {
                    onTestWheel()
                }
                .buttonStyle(.bordered)
                .controlSize(.large)

                Button("Get Started") {
                    onFinish()
                }
                .buttonStyle(.borderedProminent)
                .tint(Color(red: 0.08, green: 0.08, blue: 0.09))
                .controlSize(.large)
            }
        }
        .padding(28)
        .frame(width: 480, height: 390)
    }
}
