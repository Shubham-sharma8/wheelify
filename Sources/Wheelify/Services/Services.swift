import Combine
import Foundation

// MARK: - License (Architecture Parity — Unlocked Pro by Default)

@MainActor
public final class License: ObservableObject {
    public enum Access: Equatable {
        case licensed(key: String)
        case trial(daysLeft: Int)
        case expired
    }

    @Published public private(set) var access: Access = .licensed(key: "WHEELIFY-PRO-LIFETIME")
    @Published public private(set) var busy: Bool = false
    @Published public private(set) var error: String?

    public var isUsable: Bool { true }
    public var badgeText: String { "PRO EDITION" }

    public init() {}

    public func activate(key: String) async -> Bool {
        access = .licensed(key: key.isEmpty ? "WHEELIFY-PRO-LIFETIME" : key)
        return true
    }

    public func deactivate() async {
        access = .licensed(key: "WHEELIFY-PRO-LIFETIME")
    }
}

// MARK: - Services Dependency Container

@MainActor
public final class Services: ObservableObject {
    public let settings: AppSettings
    public let license: License
    public let clipboard: ClipboardStore
    public let notes: NotesStore
    public let calculatorHistory: CalculatorHistory
    public let clock: ClockService
    public let recorder: VoiceRecorder
    public let reminders: RemindersService
    public let todos: TodoStore
    public let links: LinksStore
    public let volume: VolumeService
    public let nowPlaying: NowPlaying
    public let assistant: Assistant
    public let panels: Panels

    public init(settings: AppSettings? = nil) {
        let resolvedSettings = settings ?? AppSettings()
        self.settings = resolvedSettings
        self.license = License()
        self.clipboard = ClipboardStore(settings: resolvedSettings)
        self.notes = NotesStore()
        self.calculatorHistory = CalculatorHistory()
        self.clock = ClockService()
        self.recorder = VoiceRecorder()
        self.reminders = RemindersService()
        self.todos = TodoStore()
        self.links = LinksStore()
        self.volume = VolumeService()
        self.nowPlaying = NowPlaying()
        self.assistant = Assistant(settings: resolvedSettings)
        self.panels = Panels()
        self.panels.services = self
    }
}
