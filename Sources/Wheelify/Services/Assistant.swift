import AppKit
import Combine
import Foundation

@MainActor
public final class Assistant: ObservableObject {
    public struct Source: Identifiable, Codable, Equatable {
        public var id: URL { url }
        public let title: String
        public let url: URL
    }

    public struct Turn: Identifiable, Codable, Equatable {
        public let id: UUID
        public let prompt: String
        public var response: String
        public let provider: String
        public let createdAt: Date
        public var sources: [Source]

        public init(
            id: UUID = UUID(),
            prompt: String,
            response: String,
            provider: String,
            createdAt: Date = Date(),
            sources: [Source] = []
        ) {
            self.id = id
            self.prompt = prompt
            self.response = response
            self.provider = provider
            self.createdAt = createdAt
            self.sources = sources
        }
    }

    @Published public private(set) var turns: [Turn] = []
    @Published public private(set) var isStreaming: Bool = false
    @Published public var errorMessage: String?

    private let settings: AppSettings
    private let historyURL: URL

    public init(settings: AppSettings, historyURL: URL = StoragePaths.file("assistant-history.json")) {
        self.settings = settings
        self.historyURL = historyURL
        loadHistory()
    }

    public func apiKey(for provider: AssistantProvider) -> String {
        Keychain.get(account: provider.keychainAccount) ?? ""
    }

    public func setAPIKey(_ key: String, for provider: AssistantProvider) {
        Keychain.set(key.trimmingCharacters(in: .whitespacesAndNewlines), account: provider.keychainAccount)
        objectWillChange.send()
    }

    public func clearHistory() {
        turns = []
        saveHistory()
    }

    public func seedDemoTurns(_ sample: [Turn]) {
        turns = sample
    }

    public func send(prompt: String) async {
        let trimmed = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !isStreaming else { return }

        errorMessage = nil
        isStreaming = true
        let provider = settings.assistantProvider
        let turn = Turn(prompt: trimmed, response: "", provider: settings.activeModelDisplayName)
        turns.append(turn)
        let turnID = turn.id

        do {
            let reply: String
            switch provider {
            case .claude:
                reply = try await callClaude(prompt: trimmed)
            case .openai:
                reply = try await callOpenAI(prompt: trimmed)
            case .gemini:
                reply = try await callGemini(prompt: trimmed)
            case .ollama:
                reply = try await callOllama(prompt: trimmed)
            }
            updateTurn(id: turnID, response: reply)
        } catch {
            let msg = error.localizedDescription
            errorMessage = msg
            updateTurn(id: turnID, response: "⚠️ \(msg)")
        }

        isStreaming = false
        saveHistory()
    }

    private func updateTurn(id: UUID, response: String) {
        turns = turns.map { t in
            guard t.id == id else { return t }
            var copy = t
            copy.response = response
            return copy
        }
    }

    private func callClaude(prompt: String) async throws -> String {
        let key = apiKey(for: .claude)
        guard !key.isEmpty else {
            throw NSError(domain: "WheelifyAI", code: 401, userInfo: [NSLocalizedDescriptionKey: "Add your Anthropic API key in Wheelify Settings → AI Assistant."])
        }
        let url = URL(string: "https://api.anthropic.com/v1/messages")!
        var req = URLRequest(url: url, timeoutInterval: 45)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "content-type")
        req.setValue(key, forHTTPHeaderField: "x-api-key")
        req.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")

        let body: [String: Any] = [
            "model": settings.claudeModel.rawValue,
            "max_tokens": 1024,
            "messages": [
                ["role": "user", "content": prompt]
            ]
        ]
        req.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, _) = try await URLSession.shared.data(for: req)
        if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let content = json["content"] as? [[String: Any]],
           let firstText = content.first?["text"] as? String {
            return firstText
        }
        if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let err = json["error"] as? [String: Any],
           let msg = err["message"] as? String {
            throw NSError(domain: "WheelifyAI", code: 400, userInfo: [NSLocalizedDescriptionKey: msg])
        }
        throw NSError(domain: "WheelifyAI", code: 500, userInfo: [NSLocalizedDescriptionKey: "Unexpected response from Anthropic API."])
    }

    private func callOpenAI(prompt: String) async throws -> String {
        let key = apiKey(for: .openai)
        guard !key.isEmpty else {
            throw NSError(domain: "WheelifyAI", code: 401, userInfo: [NSLocalizedDescriptionKey: "Add your OpenAI API key in Wheelify Settings → AI Assistant."])
        }
        let url = URL(string: "https://api.openai.com/v1/chat/completions")!
        var req = URLRequest(url: url, timeoutInterval: 45)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")

        let body: [String: Any] = [
            "model": settings.openAIModel.rawValue,
            "messages": [
                ["role": "system", "content": "You are Wheelify AI, a fast and concise macOS desktop assistant."],
                ["role": "user", "content": prompt]
            ]
        ]
        req.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, _) = try await URLSession.shared.data(for: req)
        if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let choices = json["choices"] as? [[String: Any]],
           let msg = choices.first?["message"] as? [String: Any],
           let content = msg["content"] as? String {
            return content
        }
        if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let err = json["error"] as? [String: Any],
           let msg = err["message"] as? String {
            throw NSError(domain: "WheelifyAI", code: 400, userInfo: [NSLocalizedDescriptionKey: msg])
        }
        throw NSError(domain: "WheelifyAI", code: 500, userInfo: [NSLocalizedDescriptionKey: "Unexpected response from OpenAI API."])
    }

    private func callGemini(prompt: String) async throws -> String {
        let key = apiKey(for: .gemini)
        guard !key.isEmpty else {
            throw NSError(domain: "WheelifyAI", code: 401, userInfo: [NSLocalizedDescriptionKey: "Add your Google Gemini API key in Wheelify Settings → AI Assistant."])
        }
        let endpoint = "https://generativelanguage.googleapis.com/v1beta/models/\(settings.geminiModel.rawValue):generateContent?key=\(key)"
        guard let url = URL(string: endpoint) else {
            throw NSError(domain: "WheelifyAI", code: 400, userInfo: [NSLocalizedDescriptionKey: "Invalid Gemini URL."])
        }
        var req = URLRequest(url: url, timeoutInterval: 45)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body: [String: Any] = [
            "contents": [
                ["parts": [["text": prompt]]]
            ]
        ]
        req.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, _) = try await URLSession.shared.data(for: req)
        if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let candidates = json["candidates"] as? [[String: Any]],
           let content = candidates.first?["content"] as? [String: Any],
           let parts = content["parts"] as? [[String: Any]],
           let text = parts.first?["text"] as? String {
            return text
        }
        throw NSError(domain: "WheelifyAI", code: 500, userInfo: [NSLocalizedDescriptionKey: "Unexpected response from Gemini API."])
    }

    private func callOllama(prompt: String) async throws -> String {
        let base = settings.ollamaEndpoint.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard let url = URL(string: "\(base)/api/generate") else {
            throw NSError(domain: "WheelifyAI", code: 400, userInfo: [NSLocalizedDescriptionKey: "Invalid Ollama endpoint URL."])
        }
        var req = URLRequest(url: url, timeoutInterval: 60)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body: [String: Any] = [
            "model": settings.ollamaModel,
            "prompt": prompt,
            "stream": false
        ]
        req.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, _) = try await URLSession.shared.data(for: req)
        if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let resp = json["response"] as? String {
            return resp
        }
        throw NSError(domain: "WheelifyAI", code: 500, userInfo: [NSLocalizedDescriptionKey: "Could not reach Ollama at \(base). Ensure `ollama serve` is running."])
    }

    private func loadHistory() {
        guard let data = try? Data(contentsOf: historyURL),
              let decoded = try? JSONDecoder().decode([Turn].self, from: data) else {
            return
        }
        turns = decoded
    }

    private func saveHistory() {
        let recent = Array(turns.suffix(30))
        guard let data = try? JSONEncoder().encode(recent) else { return }
        try? data.write(to: historyURL, options: .atomic)
    }
}
