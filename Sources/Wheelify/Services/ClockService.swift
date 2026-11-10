import AppKit
import Combine
import Foundation
import SwiftUI

public enum ClockTab: String, CaseIterable, Identifiable {
    case timer = "Timer"
    case stopwatch = "Stopwatch"
    case pomodoro = "Pomodoro"
    case alarm = "Alarms"

    public var id: String { rawValue }

    public var symbol: String {
        switch self {
        case .timer: return "timer"
        case .stopwatch: return "stopwatch.fill"
        case .pomodoro: return "target"
        case .alarm: return "alarm.fill"
        }
    }
}

@MainActor
public final class ClockService: ObservableObject {
    public enum PomodoroPhase: String, Equatable {
        case work = "Focus Session"
        case shortBreak = "Short Break"
        case longBreak = "Long Break"
    }

    public struct Alarm: Identifiable, Codable, Equatable {
        public let id: UUID
        public var hour: Int
        public var minute: Int
        public var label: String
        public var isEnabled: Bool
        public var lastFiredDay: Int?

        public init(
            id: UUID = UUID(),
            hour: Int,
            minute: Int,
            label: String = "Alarm",
            isEnabled: Bool = true,
            lastFiredDay: Int? = nil
        ) {
            self.id = id
            self.hour = hour
            self.minute = minute
            self.label = label
            self.isEnabled = isEnabled
            self.lastFiredDay = lastFiredDay
        }

        public var formattedTime: String {
            let h12 = (hour % 12 == 0) ? 12 : (hour % 12)
            let ampm = hour < 12 ? "AM" : "PM"
            return String(format: "%d:%02d %@", h12, minute, ampm)
        }
    }

    @Published public var selectedTab: ClockTab = .timer

    // Timer state
    @Published public var timerTotal: Double = 300
    @Published public var timerRemaining: Double = 300
    @Published public var timerRunning: Bool = false

    // Stopwatch state
    @Published public var stopwatchElapsed: Double = 0
    @Published public var stopwatchRunning: Bool = false
    @Published public var laps: [Double] = []

    // Pomodoro state
    @Published public var pomodoroPhase: PomodoroPhase = .work
    @Published public var pomodoroRemaining: Double = 25 * 60
    @Published public var pomodoroRunning: Bool = false
    @Published public var pomodoroCompletedCount: Int = 0

    // Alarms state
    @Published public var alarms: [Alarm] = []
    @Published public var activeBannerTitle: String?

    private let alarmsURL: URL
    private var tickTimer: Timer?
    private var bannerPanel: NSPanel?

    public init(alarmsURL: URL = StoragePaths.file("alarms.json")) {
        self.alarmsURL = alarmsURL
        loadAlarms()
        startTicker()
    }

    deinit {
        tickTimer?.invalidate()
    }

    private func startTicker() {
        tickTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.tick(dt: 0.1)
            }
        }
    }

    private func tick(dt: Double) {
        if timerRunning {
            timerRemaining = max(0, timerRemaining - dt)
            if timerRemaining <= 0 {
                timerRunning = false
                fireAlert(title: "Timer Complete", subtitle: Self.formatDuration(timerTotal) + " countdown finished")
            }
        }

        if stopwatchRunning {
            stopwatchElapsed += dt
        }

        if pomodoroRunning {
            pomodoroRemaining = max(0, pomodoroRemaining - dt)
            if pomodoroRemaining <= 0 {
                pomodoroRunning = false
                advancePomodoroPhase()
            }
        }

        checkAlarms()
    }

    // MARK: - Timer Controls

    public func setTimerPreset(seconds: Double) {
        timerRunning = false
        timerTotal = seconds
        timerRemaining = seconds
    }

    public func toggleTimer() {
        if timerRemaining <= 0 {
            timerRemaining = timerTotal
        }
        timerRunning.toggle()
    }

    public func resetTimer() {
        timerRunning = false
        timerRemaining = timerTotal
    }

    // MARK: - Stopwatch Controls

    public func toggleStopwatch() {
        stopwatchRunning.toggle()
    }

    public func lapStopwatch() {
        guard stopwatchElapsed > 0 else { return }
        laps = [stopwatchElapsed] + laps
    }

    public func resetStopwatch() {
        stopwatchRunning = false
        stopwatchElapsed = 0
        laps = []
    }

    // MARK: - Pomodoro Controls

    public func togglePomodoro() {
        pomodoroRunning.toggle()
    }

    public func resetPomodoro() {
        pomodoroRunning = false
        switch pomodoroPhase {
        case .work: pomodoroRemaining = 25 * 60
        case .shortBreak: pomodoroRemaining = 5 * 60
        case .longBreak: pomodoroRemaining = 15 * 60
        }
    }

    public func skipPomodoroPhase() {
        pomodoroRunning = false
        advancePomodoroPhase(silent: true)
    }

    private func advancePomodoroPhase(silent: Bool = false) {
        switch pomodoroPhase {
        case .work:
            pomodoroCompletedCount += 1
            if !silent {
                fireAlert(title: "Pomodoro Focus Done!", subtitle: "Completed #\(pomodoroCompletedCount). Time for a break.")
            }
            if pomodoroCompletedCount % 4 == 0 {
                pomodoroPhase = .longBreak
                pomodoroRemaining = 15 * 60
            } else {
                pomodoroPhase = .shortBreak
                pomodoroRemaining = 5 * 60
            }
        case .shortBreak, .longBreak:
            if !silent {
                fireAlert(title: "Break Finished", subtitle: "Ready for your next focus session.")
            }
            pomodoroPhase = .work
            pomodoroRemaining = 25 * 60
        }
    }

    // MARK: - Alarms Controls

    public func addAlarm(hour: Int, minute: Int, label: String) {
        let alarm = Alarm(hour: hour.clamped(to: 0...23), minute: minute.clamped(to: 0...59), label: label.isEmpty ? "Alarm" : label)
        alarms = (alarms + [alarm]).sorted { ($0.hour * 60 + $0.minute) < ($1.hour * 60 + $1.minute) }
        saveAlarms()
    }

    public func toggleAlarm(_ id: UUID) {
        alarms = alarms.map { a in
            guard a.id == id else { return a }
            var copy = a
            copy.isEnabled.toggle()
            return copy
        }
        saveAlarms()
    }

    public func removeAlarm(_ id: UUID) {
        alarms = alarms.filter { $0.id != id }
        saveAlarms()
    }

    private func checkAlarms() {
        let now = Date()
        let cal = Calendar.current
        let comps = cal.dateComponents([.hour, .minute, .second, .month, .day], from: now)
        guard let h = comps.hour,
              let m = comps.minute,
              let s = comps.second,
              let month = comps.month,
              let dayOfMonth = comps.day,
              s < 2 else {
            return
        }
        let day = month * 100 + dayOfMonth

        var changed = false
        alarms = alarms.map { alarm in
            guard alarm.isEnabled, alarm.hour == h, alarm.minute == m, alarm.lastFiredDay != day else {
                return alarm
            }
            var copy = alarm
            copy.lastFiredDay = day
            changed = true
            fireAlert(title: alarm.label, subtitle: "Scheduled for \(alarm.formattedTime)")
            return copy
        }
        if changed { saveAlarms() }
    }

    public func fireAlert(title: String, subtitle: String) {
        NSSound(named: NSSound.Name("Glass"))?.play()
        activeBannerTitle = title
        showFloatingAlarmBanner(title: title, subtitle: subtitle)
    }

    private func showFloatingAlarmBanner(title: String, subtitle: String) {
        let screen = NSScreen.main ?? NSScreen.screens.first
        let vf = screen?.visibleFrame ?? CGRect(x: 0, y: 0, width: 1440, height: 900)
        let size = CGSize(width: 360, height: 74)
        let rect = CGRect(x: vf.maxX - size.width - 20, y: vf.maxY - size.height - 20, width: size.width, height: size.height)

        let p: NSPanel
        if let existing = bannerPanel {
            p = existing
        } else {
            let created = NSPanel(
                contentRect: rect,
                styleMask: [.borderless, .nonactivatingPanel],
                backing: .buffered,
                defer: false
            )
            created.isFloatingPanel = true
            created.level = .statusBar
            created.backgroundColor = .clear
            created.isOpaque = false
            created.hasShadow = true
            created.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
            bannerPanel = created
            p = created
        }

        p.setFrame(rect, display: true)
        p.contentView = NSHostingView(
            rootView: AlarmBannerView(title: title, subtitle: subtitle) { [weak p, weak self] in
                p?.orderOut(nil)
                self?.activeBannerTitle = nil
            }
        )
        p.orderFrontRegardless()
    }

    public static func formatDuration(_ seconds: Double, includeTenths: Bool = false) -> String {
        let total = max(0, Int(seconds))
        let hrs = total / 3600
        let mins = (total % 3600) / 60
        let secs = total % 60
        if includeTenths {
            let tenths = Int((seconds - floor(seconds)) * 10)
            if hrs > 0 {
                return String(format: "%d:%02d:%02d.%d", hrs, mins, secs, tenths)
            }
            return String(format: "%02d:%02d.%d", mins, secs, tenths)
        }
        if hrs > 0 {
            return String(format: "%d:%02d:%02d", hrs, mins, secs)
        }
        return String(format: "%02d:%02d", mins, secs)
    }

    private func loadAlarms() {
        guard let data = try? Data(contentsOf: alarmsURL),
              let decoded = try? JSONDecoder().decode([Alarm].self, from: data) else {
            return
        }
        alarms = decoded
    }

    private func saveAlarms() {
        guard let data = try? JSONEncoder().encode(alarms) else { return }
        try? data.write(to: alarmsURL, options: .atomic)
    }
}
