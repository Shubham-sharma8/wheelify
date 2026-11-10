import AppKit
import EventKit
import SwiftUI

// MARK: - ClockTool & ClockView

@MainActor
public struct ClockTool: RingTool {
    public let services: Services

    public func makeItem() -> RingItem {
        let clock = services.clock
        let children: [RingItem] = ClockTab.allCases.map { tab in
            RingItem(
                id: "clock.\(tab.rawValue)",
                title: tab.rawValue,
                detail: "Open \(tab.rawValue)",
                icon: .symbol(tab.symbol),
                accentColor: ToolKind.clock.accentColor
            ) { ctx in
                clock.selectedTab = tab
                openClockPanel(near: ctx.cursor)
            }
        }

        let statusDetail: String = {
            if clock.timerRunning {
                return ClockService.formatDuration(clock.timerRemaining)
            }
            if clock.pomodoroRunning {
                return ClockService.formatDuration(clock.pomodoroRemaining)
            }
            if clock.stopwatchRunning {
                return ClockService.formatDuration(clock.stopwatchElapsed)
            }
            return "Timer • Pomodoro"
        }()

        return RingItem(
            id: ToolKind.clock.rawValue,
            title: ToolKind.clock.title,
            detail: statusDetail,
            icon: .symbol(ToolKind.clock.symbol),
            accentColor: ToolKind.clock.accentColor,
            children: children
        ) { ctx in
            openClockPanel(near: ctx.cursor)
        }
    }

    private func openClockPanel(near cursor: CGPoint) {
        services.panels.show(
            id: "clock",
            size: CGSize(width: 400, height: 440),
            near: cursor,
            closesWhenInactive: false,
            positionKey: "clock"
        ) { dismiss in
            ClockView(clock: services.clock, onClose: dismiss)
        }
    }
}

public struct ClockView: View {
    @ObservedObject public var clock: ClockService
    public let onClose: () -> Void

    @State private var newAlarmHour: Int = 8
    @State private var newAlarmMinute: Int = 30
    @State private var newAlarmLabel: String = "Standup"

    public init(clock: ClockService, onClose: @escaping () -> Void) {
        self.clock = clock
        self.onClose = onClose
    }

    public var body: some View {
        VStack(spacing: 0) {
            PanelHeader(
                title: "Clock & Focus Suite",
                symbol: ToolKind.clock.symbol,
                accent: ToolKind.clock.accentColor,
                onClose: onClose
            )

            Picker("", selection: $clock.selectedTab) {
                ForEach(ClockTab.allCases) { tab in
                    Text(tab.rawValue).tag(tab)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 14)
            .padding(.bottom, 12)

            Hairline()

            switch clock.selectedTab {
            case .timer:
                timerTab
            case .stopwatch:
                stopwatchTab
            case .pomodoro:
                pomodoroTab
            case .alarm:
                alarmTab
            }
        }
    }

    private var timerTab: some View {
        let progress = clock.timerTotal > 0 ? (clock.timerRemaining / clock.timerTotal) : 0
        return VStack(spacing: 16) {
            Spacer()

            ZStack {
                Circle()
                    .stroke(Color.primary.opacity(0.08), lineWidth: 8)
                    .frame(width: 150, height: 150)

                Circle()
                    .trim(from: 0, to: progress.clamped(to: 0...1))
                    .stroke(
                        ToolKind.clock.accentColor,
                        style: StrokeStyle(lineWidth: 8, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .frame(width: 150, height: 150)

                Text(ClockService.formatDuration(clock.timerRemaining))
                    .font(.system(size: 32, weight: .bold, design: .monospaced))
            }

            HStack(spacing: 8) {
                ForEach([("1m", 60.0), ("5m", 300.0), ("10m", 600.0), ("15m", 900.0), ("30m", 1800.0)], id: \.0) { label, secs in
                    Button(label) {
                        clock.setTimerPreset(seconds: secs)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
            }

            HStack(spacing: 12) {
                Button(clock.timerRunning ? "Pause" : "Start") {
                    clock.toggleTimer()
                }
                .buttonStyle(.borderedProminent)
                .tint(ToolKind.clock.accentColor)

                Button("Reset") {
                    clock.resetTimer()
                }
                .buttonStyle(.bordered)
            }

            Spacer()
        }
        .padding(16)
    }

    private var stopwatchTab: some View {
        VStack(spacing: 12) {
            Text(ClockService.formatDuration(clock.stopwatchElapsed, includeTenths: true))
                .font(.system(size: 38, weight: .bold, design: .monospaced))
                .padding(.top, 16)

            HStack(spacing: 12) {
                Button(clock.stopwatchRunning ? "Pause" : "Start") {
                    clock.toggleStopwatch()
                }
                .buttonStyle(.borderedProminent)
                .tint(ToolKind.clock.accentColor)

                Button("Lap") {
                    clock.lapStopwatch()
                }
                .buttonStyle(.bordered)
                .disabled(!clock.stopwatchRunning)

                Button("Reset") {
                    clock.resetStopwatch()
                }
                .buttonStyle(.bordered)
            }

            Hairline()

            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(Array(clock.laps.enumerated()), id: \.offset) { idx, lap in
                        HStack {
                            Text("Lap \(clock.laps.count - idx)")
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text(ClockService.formatDuration(lap, includeTenths: true))
                                .font(.system(size: 13, weight: .semibold, design: .monospaced))
                        }
                        .font(.system(size: 12.5))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        Hairline()
                    }
                }
            }
        }
    }

    private var pomodoroTab: some View {
        VStack(spacing: 16) {
            Spacer()

            Text(clock.pomodoroPhase.rawValue.uppercased())
                .font(.system(size: 11, weight: .bold))
                .tracking(1.0)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(Capsule().fill(Color.primary.opacity(0.08)))
                .foregroundStyle(Color.primary)

            Text(ClockService.formatDuration(clock.pomodoroRemaining))
                .font(.system(size: 42, weight: .bold, design: .monospaced))

            Text("Completed Sessions Today: \(clock.pomodoroCompletedCount) 🔥")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.secondary)

            HStack(spacing: 12) {
                Button(clock.pomodoroRunning ? "Pause" : "Start Focus") {
                    clock.togglePomodoro()
                }
                .buttonStyle(.borderedProminent)
                .tint(ToolKind.clock.accentColor)

                Button("Skip Phase") {
                    clock.skipPomodoroPhase()
                }
                .buttonStyle(.bordered)

                Button("Reset") {
                    clock.resetPomodoro()
                }
                .buttonStyle(.bordered)
            }

            Spacer()
        }
        .padding(16)
    }

    private var alarmTab: some View {
        VStack(spacing: 10) {
            HStack(spacing: 6) {
                Picker("Hr", selection: $newAlarmHour) {
                    ForEach(0..<24, id: \.self) { h in
                        Text(String(format: "%02d", h)).tag(h)
                    }
                }
                .labelsHidden()
                .frame(width: 58)

                Text(":")

                Picker("Min", selection: $newAlarmMinute) {
                    ForEach(0..<60, id: \.self) { m in
                        Text(String(format: "%02d", m)).tag(m)
                    }
                }
                .labelsHidden()
                .frame(width: 58)

                TextField("Label", text: $newAlarmLabel)
                    .textFieldStyle(.roundedBorder)

                Button {
                    clock.addAlarm(hour: newAlarmHour, minute: newAlarmMinute, label: newAlarmLabel)
                } label: {
                    Image(systemName: "plus")
                }
                .buttonStyle(.borderedProminent)
                .tint(ToolKind.clock.accentColor)
            }
            .padding(.horizontal, 14)
            .padding(.top, 10)

            Hairline()

            ScrollView {
                LazyVStack(spacing: 6) {
                    ForEach(clock.alarms) { alarm in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(alarm.formattedTime)
                                    .font(.system(size: 16, weight: .bold))
                                Text(alarm.label)
                                    .font(.system(size: 11.5))
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Toggle(
                                "",
                                isOn: Binding(
                                    get: { alarm.isEnabled },
                                    set: { _ in clock.toggleAlarm(alarm.id) }
                                )
                            )
                            .toggleStyle(.switch)
                            .labelsHidden()

                            Button {
                                clock.removeAlarm(alarm.id)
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

// MARK: - TodoTool & TodoView

@MainActor
public struct TodoTool: RingTool {
    public let services: Services

    public func makeItem() -> RingItem {
        let openCount = services.todos.items.filter { !$0.isDone }.count
        return RingItem(
            id: ToolKind.todo.rawValue,
            title: ToolKind.todo.title,
            detail: openCount > 0 ? "\(openCount) Open" : "All Done",
            icon: .symbol(ToolKind.todo.symbol),
            accentColor: ToolKind.todo.accentColor
        ) { ctx in
            services.panels.show(
                id: "todo",
                size: CGSize(width: 380, height: 440),
                near: ctx.cursor,
                closesWhenInactive: false,
                positionKey: "todo"
            ) { dismiss in
                TodoView(store: services.todos, onClose: dismiss)
            }
        }
    }
}

public struct TodoView: View {
    @ObservedObject public var store: TodoStore
    public let onClose: () -> Void

    @State private var draft: String = ""
    @State private var priority: TodoStore.Priority = .normal

    public init(store: TodoStore, onClose: @escaping () -> Void) {
        self.store = store
        self.onClose = onClose
    }

    public var body: some View {
        VStack(spacing: 0) {
            PanelHeader(
                title: "Quick To-Do List",
                symbol: ToolKind.todo.symbol,
                accent: ToolKind.todo.accentColor,
                onClose: onClose
            ) {
                if store.items.contains(where: \.isDone) {
                    Button("Clear Done") {
                        store.clearCompleted()
                    }
                    .font(.system(size: 11))
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)
                }
            }

            HStack(spacing: 8) {
                TextField("Add a new task…", text: $draft)
                    .textFieldStyle(.plain)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Color.primary)
                    .onSubmit(addCurrent)

                Picker("", selection: $priority) {
                    ForEach(TodoStore.Priority.allCases) { p in
                        Text(p.rawValue).tag(p)
                    }
                }
                .labelsHidden()
                .frame(width: 78)
                .controlSize(.small)

                Button(action: addCurrent) {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(ToolKind.todo.accentColor)
                }
                .buttonStyle(.plain)
            }
            .padding(10)
            .glassCard(cornerRadius: 9, fillOpacity: 0.11)
            .padding(.horizontal, 14)
            .padding(.bottom, 10)

            Hairline()

            if store.items.isEmpty {
                VStack(spacing: 8) {
                    Spacer()
                    Image(systemName: "checkmark.seal")
                        .font(.system(size: 28, weight: .medium))
                        .foregroundStyle(ToolKind.todo.accentColor.opacity(0.90))
                    Text("No tasks on your list")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color.primary.opacity(0.85))
                    Spacer()
                }
            } else {
                ScrollView {
                    LazyVStack(spacing: 4) {
                        ForEach(store.items) { item in
                            ChecklistRow(
                                title: item.title,
                                subtitle: item.priority == .normal ? nil : "Priority: \(item.priority.rawValue)",
                                isDone: item.isDone,
                                accent: ToolKind.todo.accentColor,
                                onToggle: { store.toggle(item.id) },
                                onDelete: { store.remove(item.id) }
                            )
                        }
                    }
                    .padding(10)
                }
            }
        }
    }

    private func addCurrent() {
        guard !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        store.add(draft, priority: priority)
        draft = ""
    }
}

// MARK: - LinksTool & LinksView

@MainActor
public struct LinksTool: RingTool {
    public let services: Services

    public func makeItem() -> RingItem {
        return RingItem(
            id: ToolKind.links.rawValue,
            title: ToolKind.links.title,
            detail: "\(services.links.links.count) Saved",
            icon: .symbol(ToolKind.links.symbol),
            accentColor: ToolKind.links.accentColor
        ) { ctx in
            services.panels.show(
                id: "links",
                size: CGSize(width: 400, height: 430),
                near: ctx.cursor,
                closesWhenInactive: false,
                positionKey: "links"
            ) { dismiss in
                LinksView(store: services.links, onClose: dismiss)
            }
        }
    }
}

public struct LinksView: View {
    @ObservedObject public var store: LinksStore
    public let onClose: () -> Void

    @State private var urlDraft: String = ""

    public init(store: LinksStore, onClose: @escaping () -> Void) {
        self.store = store
        self.onClose = onClose
    }

    public var body: some View {
        VStack(spacing: 0) {
            PanelHeader(
                title: "Saved Links & Bookmarks",
                symbol: ToolKind.links.symbol,
                accent: ToolKind.links.accentColor,
                onClose: onClose
            ) {
                Button {
                    if let clip = NSPasteboard.general.string(forType: .string) {
                        store.add(rawURLString: clip)
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "doc.on.clipboard")
                            .font(.system(size: 10.5, weight: .semibold))
                        Text("Paste URL")
                            .font(.system(size: 11, weight: .semibold))
                    }
                    .foregroundStyle(Color.primary)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .glassCard(cornerRadius: 7, fillOpacity: 0.14)
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 8) {
                Image(systemName: "globe")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(ToolKind.links.accentColor)
                TextField("https://example.com…", text: $urlDraft)
                    .textFieldStyle(.plain)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Color.primary)
                    .onSubmit {
                        store.add(rawURLString: urlDraft)
                        urlDraft = ""
                    }
                Button("Add") {
                    store.add(rawURLString: urlDraft)
                    urlDraft = ""
                }
                .buttonStyle(.borderedProminent)
                .tint(ToolKind.links.accentColor)
                .controlSize(.small)
            }
            .padding(10)
            .glassCard(cornerRadius: 10, fillOpacity: 0.12)
            .padding(.horizontal, 14)
            .padding(.bottom, 10)

            Hairline()

            if store.links.isEmpty {
                VStack(spacing: 8) {
                    Spacer()
                    Image(systemName: "link.badge.plus")
                        .font(.system(size: 30, weight: .medium))
                        .foregroundStyle(ToolKind.links.accentColor)
                    Text("Save links for one-click launch")
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(Color.primary.opacity(0.92))
                    Text("Enter a URL above or click Paste URL to save")
                        .font(.system(size: 11.5))
                        .foregroundStyle(Color.primary.opacity(0.68))
                    Spacer()
                }
            } else {
                ScrollView {
                    LazyVStack(spacing: 6) {
                        ForEach(store.links) { item in
                            HStack(spacing: 10) {
                                Image(systemName: "safari.fill")
                                    .font(.system(size: 16))
                                    .foregroundStyle(ToolKind.links.accentColor)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(item.title)
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(Color.primary)
                                        .lineLimit(1)
                                    Text(item.hostName)
                                        .font(.system(size: 11))
                                        .foregroundStyle(Color.primary.opacity(0.72))
                                        .lineLimit(1)
                                }

                                Spacer()

                                Button {
                                    NSWorkspace.shared.open(item.url)
                                } label: {
                                    Image(systemName: "arrow.up.right.square")
                                        .foregroundStyle(Color.primary.opacity(0.75))
                                }
                                .buttonStyle(.plain)

                                Button {
                                    store.remove(item.id)
                                } label: {
                                    Image(systemName: "trash")
                                        .font(.system(size: 11))
                                        .foregroundStyle(Color.primary.opacity(0.72))
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .glassCard(cornerRadius: 9, fillOpacity: 0.09)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                NSWorkspace.shared.open(item.url)
                            }
                        }
                    }
                    .padding(12)
                }
            }
        }
    }
}

// MARK: - RemindersTool & RemindersView

@MainActor
public struct RemindersTool: RingTool {
    public let services: Services

    public func makeItem() -> RingItem {
        return RingItem(
            id: ToolKind.reminders.rawValue,
            title: ToolKind.reminders.title,
            detail: "Apple Reminders",
            icon: .symbol(ToolKind.reminders.symbol),
            accentColor: ToolKind.reminders.accentColor
        ) { ctx in
            services.reminders.requestAccessAndReload()
            services.panels.show(
                id: "reminders",
                size: CGSize(width: 390, height: 430),
                near: ctx.cursor,
                closesWhenInactive: false,
                positionKey: "reminders"
            ) { dismiss in
                RemindersView(service: services.reminders, onClose: dismiss)
            }
        }
    }
}

public struct RemindersView: View {
    @ObservedObject public var service: RemindersService
    public let onClose: () -> Void

    @State private var titleDraft: String = ""
    @State private var due: RemindersService.Due = .none

    public init(service: RemindersService, onClose: @escaping () -> Void) {
        self.service = service
        self.onClose = onClose
    }

    public var body: some View {
        VStack(spacing: 0) {
            PanelHeader(
                title: "Apple Reminders",
                symbol: ToolKind.reminders.symbol,
                accent: ToolKind.reminders.accentColor,
                onClose: onClose
            ) {
                Button {
                    service.reload()
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 11))
                }
                .buttonStyle(.plain)
            }

            if !service.isAuthorized {
                VStack(spacing: 12) {
                    Spacer()
                    Image(systemName: "bell.badge")
                        .font(.system(size: 30))
                        .foregroundStyle(ToolKind.reminders.accentColor)
                    Text("Reminders Permission Required")
                        .font(.system(size: 13.5, weight: .semibold))
                    Button("Grant Access") {
                        service.requestAccessAndReload()
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(ToolKind.reminders.accentColor)
                    Spacer()
                }
                .padding()
            } else {
                HStack(spacing: 8) {
                    TextField("New reminder…", text: $titleDraft)
                        .textFieldStyle(.plain)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Color.primary)
                        .onSubmit(submitReminder)

                    Picker("", selection: $due) {
                        ForEach(RemindersService.Due.allCases) { d in
                            Text(d.rawValue).tag(d)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 90)
                    .controlSize(.small)

                    Button(action: submitReminder) {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 16))
                            .foregroundStyle(ToolKind.reminders.accentColor)
                    }
                    .buttonStyle(.plain)
                }
                .padding(10)
                .glassCard(cornerRadius: 9, fillOpacity: 0.11)
                .padding(.horizontal, 14)
                .padding(.bottom, 10)

                Hairline()

                ScrollView {
                    LazyVStack(spacing: 4) {
                        ForEach(service.reminders, id: \.calendarItemIdentifier) { rem in
                            ChecklistRow(
                                title: rem.title ?? "Untitled",
                                subtitle: rem.calendar?.title,
                                isDone: rem.isCompleted,
                                accent: ToolKind.reminders.accentColor,
                                onToggle: { service.complete(rem) }
                            )
                        }
                    }
                    .padding(10)
                }
            }
        }
    }

    private func submitReminder() {
        guard !titleDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        service.addReminder(title: titleDraft, due: due)
        titleDraft = ""
    }
}
