import AVFoundation
import Combine
import EventKit
import Foundation

// MARK: - NotesStore

@MainActor
public final class NotesStore: ObservableObject {
    public struct Note: Identifiable, Codable, Equatable {
        public let id: UUID
        public var title: String
        public var body: String
        public var updatedAt: Date
        public var isPinned: Bool

        public init(
            id: UUID = UUID(),
            title: String = "Untitled Note",
            body: String = "",
            updatedAt: Date = Date(),
            isPinned: Bool = false
        ) {
            self.id = id
            self.title = title
            self.body = body
            self.updatedAt = updatedAt
            self.isPinned = isPinned
        }

        public var displayTitle: String {
            let firstLine = body
                .split(separator: "\n", omittingEmptySubsequences: true)
                .first
                .map(String.init)?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            if !title.isEmpty && title != "Untitled Note" {
                return title
            }
            if !firstLine.isEmpty {
                return firstLine.replacingOccurrences(of: "# ", with: "")
            }
            return "Quick Scratchpad"
        }
    }

    @Published public private(set) var notes: [Note] = []
    @Published public var selectedNoteID: UUID?

    private let fileURL: URL

    public init(fileURL: URL = StoragePaths.file("notes.json")) {
        self.fileURL = fileURL
        load()
        if notes.isEmpty {
            let welcome = Note(
                title: "Welcome to Wheelify Notes",
                body: "# Wheelify Scratchpad\nCapture thoughts, code snippets, or markdown lists directly from the radial wheel.\n\n- Press **⌥ Space** to summon the wheel\n- Type math or conversions right inside the wheel!"
            )
            notes = [welcome]
            selectedNoteID = welcome.id
            save()
        } else {
            selectedNoteID = notes.first?.id
        }
    }

    public func createNote() -> Note {
        let note = Note(title: "Untitled Note", body: "")
        notes = [note] + notes
        selectedNoteID = note.id
        save()
        return note
    }

    public func updateBody(_ body: String, for id: UUID) {
        notes = notes.map { n in
            guard n.id == id else { return n }
            var copy = n
            copy.body = body
            copy.updatedAt = Date()
            return copy
        }
        save()
    }

    public func togglePin(_ id: UUID) {
        notes = notes.map { n in
            guard n.id == id else { return n }
            var copy = n
            copy.isPinned.toggle()
            return copy
        }
        save()
    }

    public func delete(_ id: UUID) {
        notes = notes.filter { $0.id != id }
        if selectedNoteID == id {
            selectedNoteID = notes.first?.id
        }
        save()
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let decoded = try? JSONDecoder().decode([Note].self, from: data) else {
            return
        }
        notes = decoded
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(notes) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }
}

// MARK: - TodoStore

@MainActor
public final class TodoStore: ObservableObject {
    public enum Priority: String, CaseIterable, Codable, Identifiable {
        case low = "Low"
        case normal = "Normal"
        case high = "High"

        public var id: String { rawValue }
    }

    public struct Item: Identifiable, Codable, Equatable {
        public let id: UUID
        public var title: String
        public var isDone: Bool
        public var priority: Priority
        public var createdAt: Date

        public init(
            id: UUID = UUID(),
            title: String,
            isDone: Bool = false,
            priority: Priority = .normal,
            createdAt: Date = Date()
        ) {
            self.id = id
            self.title = title
            self.isDone = isDone
            self.priority = priority
            self.createdAt = createdAt
        }
    }

    @Published public private(set) var items: [Item] = []
    private let fileURL: URL

    public init(fileURL: URL = StoragePaths.file("todos.json")) {
        self.fileURL = fileURL
        load()
    }

    public func add(_ title: String, priority: Priority = .normal) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let newItem = Item(title: trimmed, priority: priority)
        items = [newItem] + items
        save()
    }

    public func toggle(_ id: UUID) {
        items = items.map { item in
            guard item.id == id else { return item }
            var copy = item
            copy.isDone.toggle()
            return copy
        }
        save()
    }

    public func remove(_ id: UUID) {
        items = items.filter { $0.id != id }
        save()
    }

    public func clearCompleted() {
        items = items.filter { !$0.isDone }
        save()
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let decoded = try? JSONDecoder().decode([Item].self, from: data) else {
            return
        }
        items = decoded
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(items) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }
}

// MARK: - LinksStore

@MainActor
public final class LinksStore: ObservableObject {
    public struct SavedLink: Identifiable, Codable, Equatable {
        public let id: UUID
        public var url: URL
        public var title: String
        public var addedAt: Date

        public init(id: UUID = UUID(), url: URL, title: String, addedAt: Date = Date()) {
            self.id = id
            self.url = url
            self.title = title
            self.addedAt = addedAt
        }

        public var hostName: String {
            url.host ?? url.absoluteString
        }
    }

    @Published public private(set) var links: [SavedLink] = []
    private let fileURL: URL

    public init(fileURL: URL = StoragePaths.file("links.json")) {
        self.fileURL = fileURL
        load()
    }

    public func add(rawURLString: String) {
        var str = rawURLString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !str.isEmpty else { return }
        if !str.contains("://") {
            str = "https://" + str
        }
        guard let url = URL(string: str) else { return }

        let fallbackTitle = url.host ?? url.absoluteString
        let link = SavedLink(url: url, title: fallbackTitle)
        links = [link] + links.filter { $0.url != url }
        save()

        fetchPageTitle(for: link.id, url: url)
    }

    public func remove(_ id: UUID) {
        links = links.filter { $0.id != id }
        save()
    }

    private func fetchPageTitle(for id: UUID, url: URL) {
        var req = URLRequest(url: url, timeoutInterval: 6)
        req.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 14_0)", forHTTPHeaderField: "User-Agent")
        URLSession.shared.dataTask(with: req) { [weak self] data, _, _ in
            guard let data,
                  let html = String(data: data.prefix(65536), encoding: .utf8) ?? String(data: data.prefix(65536), encoding: .ascii),
                  let regex = try? NSRegularExpression(pattern: "<title[^>]*>(.*?)</title>", options: [.caseInsensitive, .dotMatchesLineSeparators]),
                  let match = regex.firstMatch(in: html, range: NSRange(html.startIndex..., in: html)),
                  let range = Range(match.range(at: 1), in: html) else {
                return
            }
            let title = String(html[range])
                .replacingOccurrences(of: "&amp;", with: "&")
                .replacingOccurrences(of: "&#39;", with: "'")
                .replacingOccurrences(of: "&quot;", with: "\"")
                .trimmingCharacters(in: .whitespacesAndNewlines)

            guard !title.isEmpty else { return }
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.links = self.links.map { item in
                    guard item.id == id else { return item }
                    var copy = item
                    copy.title = title
                    return copy
                }
                self.save()
            }
        }.resume()
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let decoded = try? JSONDecoder().decode([SavedLink].self, from: data) else {
            return
        }
        links = decoded
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(links) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }
}

// MARK: - RemindersService

@MainActor
public final class RemindersService: ObservableObject {
    public enum Due: String, CaseIterable, Identifiable {
        case none = "No Date"
        case inAnHour = "In 1 Hr"
        case tonight = "Tonight"
        case tomorrow = "Tomorrow"

        public var id: String { rawValue }

        public func resolveDate() -> DateComponents? {
            let cal = Calendar.current
            let now = Date()
            switch self {
            case .none:
                return nil
            case .inAnHour:
                guard let target = cal.date(byAdding: .hour, value: 1, to: now) else { return nil }
                return cal.dateComponents([.year, .month, .day, .hour, .minute], from: target)
            case .tonight:
                var comps = cal.dateComponents([.year, .month, .day], from: now)
                comps.hour = 20
                comps.minute = 0
                return comps
            case .tomorrow:
                guard let tom = cal.date(byAdding: .day, value: 1, to: now) else { return nil }
                var comps = cal.dateComponents([.year, .month, .day], from: tom)
                comps.hour = 9
                comps.minute = 0
                return comps
            }
        }
    }

    @Published public private(set) var reminders: [EKReminder] = []
    @Published public private(set) var isAuthorized: Bool = false

    private let store = EKEventStore()

    public init() {}

    public func requestAccessAndReload() {
        store.requestFullAccessToReminders { [weak self] granted, _ in
            Task { @MainActor in
                self?.isAuthorized = granted
                if granted {
                    self?.reload()
                }
            }
        }
    }

    public func reload() {
        let predicate = store.predicateForIncompleteReminders(
            withDueDateStarting: nil,
            ending: nil,
            calendars: nil
        )
        store.fetchReminders(matching: predicate) { [weak self] fetched in
            Task { @MainActor in
                self?.reminders = fetched ?? []
            }
        }
    }

    public func addReminder(title: String, due: Due) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, isAuthorized else { return }
        let rem = EKReminder(eventStore: store)
        rem.title = trimmed
        rem.calendar = store.defaultCalendarForNewReminders()
        if let comps = due.resolveDate() {
            rem.dueDateComponents = comps
        }
        try? store.save(rem, commit: true)
        reload()
    }

    public func complete(_ reminder: EKReminder) {
        reminder.isCompleted = true
        try? store.save(reminder, commit: true)
        reload()
    }
}

// MARK: - VoiceRecorder

@MainActor
public final class VoiceRecorder: NSObject, ObservableObject {
    public struct Memo: Identifiable, Equatable {
        public let id: String
        public let url: URL
        public let title: String
        public let createdAt: Date
        public let duration: TimeInterval

        public var idValue: String { id }
    }

    @Published public private(set) var isRecording: Bool = false
    @Published public private(set) var elapsed: TimeInterval = 0
    @Published public private(set) var level: Float = 0.05
    @Published public private(set) var memos: [Memo] = []
    @Published public private(set) var playingURL: URL?

    private var recorder: AVAudioRecorder?
    private var player: AVAudioPlayer?
    private var meterTimer: Timer?

    public var memosFolder: URL {
        let music = FileManager.default.urls(for: .musicDirectory, in: .userDomainMask).first
            ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Music")
        let dir = music.appendingPathComponent("Wheelify Memos", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    override public init() {
        super.init()
        reloadMemos()
    }

    public func toggleRecording() {
        if isRecording {
            stopRecording()
        } else {
            startRecording()
        }
    }

    public func startRecording() {
        let fmt = DateFormatter()
        fmt.dateFormat = "yyyy-MM-dd HH.mm.ss"
        let filename = "Memo \(fmt.string(from: Date())).m4a"
        let fileURL = memosFolder.appendingPathComponent(filename)

        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44100.0,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]

        do {
            let rec = try AVAudioRecorder(url: fileURL, settings: settings)
            rec.isMeteringEnabled = true
            rec.prepareToRecord()
            rec.record()
            recorder = rec
            isRecording = true
            elapsed = 0

            meterTimer?.invalidate()
            meterTimer = Timer.scheduledTimer(withTimeInterval: 0.08, repeats: true) { [weak self] _ in
                Task { @MainActor in
                    guard let self, let rec = self.recorder, self.isRecording else { return }
                    rec.updateMeters()
                    self.elapsed = rec.currentTime
                    let db = rec.averagePower(forChannel: 0)
                    let norm = pow(10.0, (0.05 * db)).clamped(to: 0.05...1.0)
                    self.level = norm
                }
            }
        } catch {
            Toast.show("Microphone access required", style: .warning)
        }
    }

    public func stopRecording() {
        meterTimer?.invalidate()
        meterTimer = nil
        recorder?.stop()
        recorder = nil
        isRecording = false
        level = 0.05
        reloadMemos()
    }

    public func togglePlay(_ memo: Memo) {
        if playingURL == memo.url {
            player?.stop()
            playingURL = nil
            return
        }
        do {
            let p = try AVAudioPlayer(contentsOf: memo.url)
            p.play()
            player = p
            playingURL = memo.url
        } catch {
            playingURL = nil
        }
    }

    public func delete(_ memo: Memo) {
        if playingURL == memo.url {
            player?.stop()
            playingURL = nil
        }
        try? FileManager.default.removeItem(at: memo.url)
        reloadMemos()
    }

    public func reloadMemos() {
        guard let urls = try? FileManager.default.contentsOfDirectory(
            at: memosFolder,
            includingPropertiesForKeys: [.creationDateKey],
            options: [.skipsHiddenFiles]
        ) else {
            return
        }
        let audioFiles = urls.filter { ["m4a", "wav", "mp3"].contains($0.pathExtension.lowercased()) }
        var loaded: [Memo] = []
        for url in audioFiles {
            let created = (try? url.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? Date()
            let p = try? AVAudioPlayer(contentsOf: url)
            loaded.append(
                Memo(
                    id: url.lastPathComponent,
                    url: url,
                    title: url.deletingPathExtension().lastPathComponent,
                    createdAt: created,
                    duration: p?.duration ?? 0
                )
            )
        }
        memos = loaded.sorted { $0.createdAt > $1.createdAt }
    }
}
