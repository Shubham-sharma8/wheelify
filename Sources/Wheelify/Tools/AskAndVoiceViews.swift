import AppKit
import SwiftUI

// MARK: - AskTool & AskView

@MainActor
public struct AskTool: RingTool {
    public let services: Services

    public func makeItem() -> RingItem {
        return RingItem(
            id: ToolKind.ask.rawValue,
            title: ToolKind.ask.title,
            detail: services.settings.activeModelDisplayName,
            icon: .symbol(ToolKind.ask.symbol),
            accentColor: ToolKind.ask.accentColor
        ) { ctx in
            services.panels.show(
                id: "ask",
                size: CGSize(width: 460, height: 540),
                near: ctx.cursor,
                closesWhenInactive: false,
                positionKey: "ask"
            ) { dismiss in
                AskView(
                    assistant: services.assistant,
                    settings: services.settings,
                    onClose: dismiss
                )
            }
        }
    }
}

public struct AskView: View {
    @ObservedObject public var assistant: Assistant
    @ObservedObject public var settings: AppSettings
    public let onClose: () -> Void

    @State private var prompt: String = ""

    public init(assistant: Assistant, settings: AppSettings, onClose: @escaping () -> Void) {
        self.assistant = assistant
        self.settings = settings
        self.onClose = onClose
    }

    public var body: some View {
        VStack(spacing: 0) {
            PanelHeader(
                title: "Wheelify AI Assistant",
                symbol: ToolKind.ask.symbol,
                accent: ToolKind.ask.accentColor,
                onClose: onClose
            ) {
                if !assistant.turns.isEmpty {
                    Button("Clear") {
                        assistant.clearHistory()
                    }
                    .font(.system(size: 11, weight: .semibold))
                    .buttonStyle(.plain)
                    .foregroundStyle(Color.primary.opacity(0.78))
                }
            }

            // Provider + Latest AI Model Selector Bar
            HStack(spacing: 8) {
                Picker("", selection: $settings.assistantProvider) {
                    ForEach(AssistantProvider.allCases) { p in
                        Text(p.label).tag(p)
                    }
                }
                .labelsHidden()
                .frame(width: 150)
                .controlSize(.small)

                modelPicker
                    .controlSize(.small)

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 10)

            Hairline()

            if assistant.turns.isEmpty {
                VStack(spacing: 12) {
                    Spacer()
                    Image(systemName: "sparkles")
                        .font(.system(size: 28, weight: .regular))
                        .foregroundStyle(Color.primary.opacity(0.75))
                    Text("Ask Anything Instantly")
                        .font(.system(size: 15.5, weight: .semibold))
                        .foregroundStyle(Color.primary)
                    Text("Powered by \(settings.activeModelDisplayName) — Claude Opus 5.5, Fable 5.2, GPT-6 Astra, GPT-6.1 Sol, Gemini 4 Argon, or local Ollama.")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color.primary.opacity(0.75))
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 340)
                    Spacer()
                }
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 12) {
                            ForEach(assistant.turns) { turn in
                                VStack(alignment: .leading, spacing: 8) {
                                    HStack {
                                        Text(turn.prompt)
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundStyle(Color.primary)
                                        Spacer()
                                        Text(turn.provider)
                                            .font(.system(size: 9.5, weight: .bold))
                                            .padding(.horizontal, 7)
                                            .padding(.vertical, 2.5)
                                            .background(Capsule().fill(ToolKind.ask.accentColor.opacity(0.24)))
                                            .foregroundStyle(ToolKind.ask.accentColor)
                                    }

                                    if turn.response.isEmpty {
                                        HStack(spacing: 6) {
                                            ProgressView().controlSize(.small)
                                            Text("Thinking with \(settings.activeModelDisplayName)…")
                                                .font(.system(size: 12, weight: .medium))
                                                .foregroundStyle(Color.primary.opacity(0.75))
                                        }
                                    } else {
                                        Text(turn.response)
                                            .font(.system(size: 12.5))
                                            .foregroundStyle(Color.primary.opacity(0.92))
                                            .textSelection(.enabled)

                                        HStack {
                                            Spacer()
                                            Button {
                                                NSPasteboard.general.clearContents()
                                                NSPasteboard.general.setString(turn.response, forType: .string)
                                                Toast.show("Copied response", style: .success)
                                            } label: {
                                                Label("Copy", systemImage: "doc.on.doc")
                                                    .font(.system(size: 10.5, weight: .semibold))
                                            }
                                            .buttonStyle(.plain)
                                            .foregroundStyle(Color.primary.opacity(0.75))
                                        }
                                    }
                                }
                                .padding(12)
                                .glassCard(cornerRadius: 11, fillOpacity: 0.10)
                                .id(turn.id)
                            }
                        }
                        .padding(14)
                    }
                    .onChange(of: assistant.turns.count) {
                        if let lastID = assistant.turns.last?.id {
                            proxy.scrollTo(lastID, anchor: .bottom)
                        }
                    }
                }
            }

            Hairline()

            HStack(spacing: 8) {
                TextField("Ask \(settings.activeModelDisplayName) a question, explain code, or draft text…", text: $prompt)
                    .textFieldStyle(.plain)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Color.primary)
                    .onSubmit(submitPrompt)

                Button(action: submitPrompt) {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(prompt.isEmpty || assistant.isStreaming ? Color.primary.opacity(0.45) : ToolKind.ask.accentColor)
                }
                .buttonStyle(.plain)
                .disabled(prompt.isEmpty || assistant.isStreaming)
            }
            .padding(12)
            .background(Color.primary.opacity(0.08))
        }
    }

    @ViewBuilder
    private var modelPicker: some View {
        switch settings.assistantProvider {
        case .claude:
            Picker("", selection: $settings.claudeModel) {
                ForEach(ClaudeModel.allCases) { m in
                    Text(m.label).tag(m)
                }
            }
            .labelsHidden()
        case .openai:
            Picker("", selection: $settings.openAIModel) {
                ForEach(OpenAIModel.allCases) { m in
                    Text(m.label).tag(m)
                }
            }
            .labelsHidden()
        case .gemini:
            Picker("", selection: $settings.geminiModel) {
                ForEach(GeminiModel.allCases) { m in
                    Text(m.label).tag(m)
                }
            }
            .labelsHidden()
        case .ollama:
            HStack(spacing: 4) {
                TextField("Model (e.g. qwen3.5)", text: $settings.ollamaModel)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 140)
                Menu {
                    ForEach(OllamaPresetModel.allCases) { preset in
                        Button(preset.rawValue) {
                            settings.ollamaModel = preset.rawValue
                        }
                    }
                } label: {
                    Image(systemName: "chevron.down.circle")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.primary.opacity(0.8))
                }
                .menuStyle(.borderlessButton)
                .frame(width: 20)
            }
        }
    }

    private func submitPrompt() {
        let q = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty, !assistant.isStreaming else { return }
        prompt = ""
        Task {
            await assistant.send(prompt: q)
        }
    }
}

// MARK: - VoiceMemoTool & VoiceMemoView

@MainActor
public struct VoiceMemoTool: RingTool {
    public let services: Services

    public func makeItem() -> RingItem {
        let rec = services.recorder
        return RingItem(
            id: ToolKind.voiceMemo.rawValue,
            title: ToolKind.voiceMemo.title,
            detail: rec.isRecording ? "Recording…" : "\(rec.memos.count) Memos",
            icon: .symbol(ToolKind.voiceMemo.symbol),
            accentColor: ToolKind.voiceMemo.accentColor
        ) { ctx in
            services.panels.show(
                id: "voiceMemo",
                size: CGSize(width: 380, height: 420),
                near: ctx.cursor,
                closesWhenInactive: false,
                positionKey: "voiceMemo"
            ) { dismiss in
                VoiceMemoView(recorder: services.recorder, onClose: dismiss)
            }
        }
    }
}

public struct VoiceMemoView: View {
    @ObservedObject public var recorder: VoiceRecorder
    public let onClose: () -> Void

    public init(recorder: VoiceRecorder, onClose: @escaping () -> Void) {
        self.recorder = recorder
        self.onClose = onClose
    }

    public var body: some View {
        VStack(spacing: 0) {
            PanelHeader(
                title: "Voice Memos",
                symbol: ToolKind.voiceMemo.symbol,
                accent: ToolKind.voiceMemo.accentColor,
                onClose: onClose
            ) {
                Button {
                    NSWorkspace.shared.open(recorder.memosFolder)
                } label: {
                    Image(systemName: "folder")
                        .font(.system(size: 11))
                }
                .buttonStyle(.plain)
                .help("Open Memos Folder in Finder")
            }

            // Live Waveform & Record Controls
            VStack(spacing: 12) {
                LevelBars(level: recorder.level, isRecording: recorder.isRecording)
                    .frame(height: 36)

                Text(ClockService.formatDuration(recorder.elapsed, includeTenths: true))
                    .font(.system(size: 24, weight: .bold, design: .monospaced))

                Button {
                    recorder.toggleRecording()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: recorder.isRecording ? "stop.fill" : "mic.fill")
                        Text(recorder.isRecording ? "Stop Recording" : "Start Recording")
                            .font(.system(size: 13, weight: .semibold))
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                }
                .buttonStyle(.borderedProminent)
                .tint(ToolKind.voiceMemo.accentColor)
            }
            .padding(14)
            .background(Color.primary.opacity(0.04))

            Hairline()

            if recorder.memos.isEmpty {
                VStack(spacing: 8) {
                    Spacer()
                    Image(systemName: "waveform")
                        .font(.system(size: 28))
                        .foregroundStyle(.secondary)
                    Text("No voice memos recorded yet")
                        .font(.system(size: 12.5))
                        .foregroundStyle(.secondary)
                    Spacer()
                }
            } else {
                ScrollView {
                    LazyVStack(spacing: 6) {
                        ForEach(recorder.memos) { memo in
                            let isPlaying = recorder.playingURL == memo.url
                            HStack(spacing: 10) {
                                Button {
                                    recorder.togglePlay(memo)
                                } label: {
                                    Image(systemName: isPlaying ? "stop.circle.fill" : "play.circle.fill")
                                        .font(.system(size: 22))
                                        .foregroundStyle(ToolKind.voiceMemo.accentColor)
                                }
                                .buttonStyle(.plain)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(memo.title)
                                        .font(.system(size: 12.5, weight: .semibold))
                                        .lineLimit(1)
                                    Text(ClockService.formatDuration(memo.duration))
                                        .font(.system(size: 11, design: .monospaced))
                                        .foregroundStyle(.secondary)
                                }

                                Spacer()

                                Button {
                                    NSWorkspace.shared.activateFileViewerSelecting([memo.url])
                                } label: {
                                    Image(systemName: "magnifyingglass")
                                        .font(.system(size: 11))
                                        .foregroundStyle(.secondary)
                                }
                                .buttonStyle(.plain)

                                Button {
                                    recorder.delete(memo)
                                } label: {
                                    Image(systemName: "trash")
                                        .font(.system(size: 11))
                                        .foregroundStyle(.secondary)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(
                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                    .fill(Color.primary.opacity(0.05))
                            )
                        }
                    }
                    .padding(12)
                }
            }
        }
    }
}

struct LevelBars: View {
    let level: Float
    let isRecording: Bool

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<18, id: \.self) { idx in
                let centerDist = abs(Double(idx) - 8.5) / 8.5
                let factor = max(0.15, 1.0 - centerDist * 0.75)
                let height = isRecording
                    ? max(6, CGFloat(Double(level) * factor * 36.0))
                    : 6
                Capsule()
                    .fill(
                        isRecording
                            ? ToolKind.voiceMemo.accentColor
                            : Color.secondary.opacity(0.35)
                    )
                    .frame(width: 4, height: height)
                    .animation(.easeOut(duration: 0.08), value: level)
            }
        }
    }
}
