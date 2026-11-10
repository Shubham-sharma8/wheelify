import AppKit
import SwiftUI

// MARK: - ClipboardTool & ClipboardPickerView

@MainActor
public struct ClipboardTool: RingTool {
    public let services: Services

    public func makeItem() -> RingItem {
        let count = services.clipboard.items.count
        return RingItem(
            id: ToolKind.clipboard.rawValue,
            title: ToolKind.clipboard.title,
            detail: count > 0 ? "\(count) Clips" : "Empty",
            icon: .symbol(ToolKind.clipboard.symbol),
            accentColor: ToolKind.clipboard.accentColor
        ) { ctx in
            services.panels.show(
                id: "clipboard",
                size: CGSize(width: 440, height: 480),
                near: ctx.cursor,
                closesWhenInactive: true
            ) { dismiss in
                ClipboardPickerView(
                    store: services.clipboard,
                    onPick: { item in
                        dismiss()
                        services.clipboard.paste(item, into: ctx.frontApp)
                    },
                    onClose: dismiss
                )
            }
        }
    }
}

public struct ClipboardPickerView: View {
    @ObservedObject public var store: ClipboardStore
    public let onPick: (ClipItem) -> Void
    public let onClose: () -> Void

    @State private var query: String = ""
    @State private var showPinnedOnly: Bool = false
    @State private var hoveredID: UUID?

    public init(
        store: ClipboardStore,
        onPick: @escaping (ClipItem) -> Void,
        onClose: @escaping () -> Void
    ) {
        self.store = store
        self.onPick = onPick
        self.onClose = onClose
    }

    private var filteredItems: [ClipItem] {
        store.items.filter { item in
            if showPinnedOnly && !item.isPinned { return false }
            let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { return true }
            return item.previewTitle.localizedCaseInsensitiveContains(trimmed)
        }
    }

    public var body: some View {
        VStack(spacing: 0) {
            PanelHeader(
                title: "Clipboard Manager",
                symbol: ToolKind.clipboard.symbol,
                accent: ToolKind.clipboard.accentColor,
                onClose: onClose
            ) {
                HStack(spacing: 8) {
                    Button {
                        showPinnedOnly.toggle()
                    } label: {
                        Image(systemName: showPinnedOnly ? "pin.fill" : "pin")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(showPinnedOnly ? Color.primary : .secondary)
                            .frame(width: 24, height: 24)
                            .background(Circle().fill(Color.primary.opacity(0.06)))
                    }
                    .buttonStyle(.plain)
                    .help("Show Pinned Only")

                    if !store.items.isEmpty {
                        Button("Clear") {
                            store.clearAll(keepPinned: true)
                        }
                        .font(.system(size: 11, weight: .medium))
                        .buttonStyle(.plain)
                        .foregroundStyle(.secondary)
                    }
                }
            }

            // Search bar
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color.primary.opacity(0.75))
                TextField("Filter clipboard history…", text: $query)
                    .textFieldStyle(.plain)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Color.primary)
                if !query.isEmpty {
                    Button {
                        query = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(Color.primary.opacity(0.75))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .glassCard(cornerRadius: 9, fillOpacity: 0.11)
            .padding(.horizontal, 14)
            .padding(.bottom, 10)

            Hairline()

            if filteredItems.isEmpty {
                VStack(spacing: 10) {
                    Spacer()
                    Image(systemName: "doc.on.clipboard")
                        .font(.system(size: 30, weight: .regular))
                        .foregroundStyle(Color.primary.opacity(0.72))
                    Text(query.isEmpty ? "No clipboard items yet" : "No matching clips")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color.primary.opacity(0.82))
                    Spacer()
                }
            } else {
                ScrollView {
                    LazyVStack(spacing: 6) {
                        ForEach(Array(filteredItems.enumerated()), id: \.element.id) { index, item in
                            clipRow(item, index: index)
                        }
                    }
                    .padding(12)
                }
            }
        }
    }

    private func clipRow(_ item: ClipItem, index: Int) -> some View {
        let isHovered = hoveredID == item.id
        return HStack(spacing: 10) {
            if let swatch = item.detectedHexColor {
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(swatch)
                    .frame(width: 24, height: 24)
                    .overlay(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.3), lineWidth: 1)
                    )
            } else if case .image(let nsImg, _) = item.kind {
                Image(nsImage: nsImg)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: 34, height: 34)
                    .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            } else {
                Text("\(index + 1)")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 20, height: 20)
                    .background(Circle().fill(Color.primary.opacity(0.06)))
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(item.previewTitle)
                    .font(.system(size: 12.5, weight: .medium, design: .monospaced))
                    .foregroundStyle(.primary)
                    .lineLimit(2)

                Text(item.metadataSubtitle)
                    .font(.system(size: 10.5))
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 4)

            if isHovered || item.isPinned {
                HStack(spacing: 6) {
                    if item.textValue != nil {
                        Menu {
                            ForEach(ClipboardTransform.allCases) { tf in
                                Button(tf.rawValue) {
                                    store.transformItem(item, using: tf)
                                }
                            }
                        } label: {
                            Image(systemName: "wand.and.stars")
                                .font(.system(size: 11))
                                .foregroundStyle(Color.primary.opacity(0.75))
                        }
                        .menuStyle(.borderlessButton)
                        .frame(width: 20)
                        .help("Transform Text")
                    }

                    Button {
                        store.togglePin(item.id)
                    } label: {
                        Image(systemName: item.isPinned ? "pin.fill" : "pin")
                            .font(.system(size: 11))
                            .foregroundStyle(item.isPinned ? Color.primary : .secondary)
                    }
                    .buttonStyle(.plain)

                    Button {
                        store.remove(item.id)
                    } label: {
                        Image(systemName: "trash")
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(isHovered ? Color.primary.opacity(0.07) : Color.primary.opacity(0.035))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(isHovered ? Color.primary.opacity(0.16) : Color.primary.opacity(0.08), lineWidth: 1)
        )
        .contentShape(Rectangle())
        .onTapGesture {
            onPick(item)
        }
        .onHover { hovering in
            hoveredID = hovering ? item.id : nil
        }
    }
}

// MARK: - NotesTool & NotesView

@MainActor
public struct NotesTool: RingTool {
    public let services: Services

    public func makeItem() -> RingItem {
        return RingItem(
            id: ToolKind.notes.rawValue,
            title: ToolKind.notes.title,
            detail: "\(services.notes.notes.count) Notes",
            icon: .symbol(ToolKind.notes.symbol),
            accentColor: ToolKind.notes.accentColor
        ) { ctx in
            services.panels.showNotes(near: ctx.cursor)
        }
    }
}

public struct NotesView: View {
    @ObservedObject public var store: NotesStore
    public let onClose: () -> Void

    @State private var search: String = ""

    public init(store: NotesStore, onClose: @escaping () -> Void) {
        self.store = store
        self.onClose = onClose
    }

    private var filteredNotes: [NotesStore.Note] {
        let q = search.trimmingCharacters(in: .whitespacesAndNewlines)
        let base = store.notes.sorted { ($0.isPinned ? 1 : 0, $0.updatedAt) > ($1.isPinned ? 1 : 0, $1.updatedAt) }
        guard !q.isEmpty else { return base }
        return base.filter { $0.body.localizedCaseInsensitiveContains(q) || $0.displayTitle.localizedCaseInsensitiveContains(q) }
    }

    public var body: some View {
        VStack(spacing: 0) {
            PanelHeader(
                title: "Scratchpad & Notes",
                symbol: ToolKind.notes.symbol,
                accent: ToolKind.notes.accentColor,
                onClose: onClose
            ) {
                Button {
                    _ = store.createNote()
                } label: {
                    Label("New", systemImage: "plus")
                        .font(.system(size: 11.5, weight: .semibold))
                }
                .buttonStyle(.borderedProminent)
                .tint(ToolKind.notes.accentColor)
                .controlSize(.small)
            }

            Hairline()

            HStack(spacing: 0) {
                // Sidebar
                VStack(spacing: 6) {
                    TextField("Search…", text: $search)
                        .textFieldStyle(.roundedBorder)
                        .controlSize(.small)
                        .padding(.horizontal, 8)
                        .padding(.top, 8)

                    ScrollView {
                        LazyVStack(spacing: 4) {
                            ForEach(filteredNotes) { note in
                                let isSelected = store.selectedNoteID == note.id
                                HStack(spacing: 6) {
                                    if note.isPinned {
                                        Image(systemName: "pin.fill")
                                            .font(.system(size: 9))
                                            .foregroundStyle(.yellow)
                                    }
                                    Text(note.displayTitle)
                                        .font(.system(size: 12, weight: isSelected ? .semibold : .regular))
                                        .lineLimit(1)
                                    Spacer(minLength: 2)
                                }
                                .padding(.horizontal, 8)
                                .padding(.vertical, 6)
                                .background(
                                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                                        .fill(isSelected ? ToolKind.notes.accentColor.opacity(0.22) : Color.clear)
                                )
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    store.selectedNoteID = note.id
                                }
                                .contextMenu {
                                    Button(note.isPinned ? "Unpin" : "Pin") {
                                        store.togglePin(note.id)
                                    }
                                    Button("Delete", role: .destructive) {
                                        store.delete(note.id)
                                    }
                                }
                            }
                        }
                        .padding(6)
                    }
                }
                .frame(width: 155)
                .background(Color.primary.opacity(0.035))

                Rectangle()
                    .fill(Color.primary.opacity(0.08))
                    .frame(width: 1)

                // Editor pane
                if let activeID = store.selectedNoteID,
                   let note = store.notes.first(where: { $0.id == activeID }) {
                    VStack(spacing: 0) {
                        TextEditor(
                            text: Binding(
                                get: { note.body },
                                set: { store.updateBody($0, for: activeID) }
                            )
                        )
                        .font(.system(size: 13))
                        .scrollContentBackground(.hidden)
                        .padding(10)

                        Hairline()

                        HStack {
                            let words = note.body.split(whereSeparator: \.isWhitespace).count
                            Text("\(note.body.count) chars • \(words) words")
                                .font(.system(size: 10.5))
                                .foregroundStyle(.secondary)

                            Spacer()

                            Button {
                                NSPasteboard.general.clearContents()
                                NSPasteboard.general.setString(note.body, forType: .string)
                                Toast.show("Note copied to clipboard", style: .success)
                            } label: {
                                Label("Copy", systemImage: "doc.on.doc")
                                    .font(.system(size: 11))
                            }
                            .buttonStyle(.plain)
                            .foregroundStyle(Color.primary.opacity(0.75))

                            if store.notes.count > 1 {
                                Button {
                                    store.delete(activeID)
                                } label: {
                                    Image(systemName: "trash")
                                        .font(.system(size: 11))
                                        .foregroundStyle(.secondary)
                                }
                                .buttonStyle(.plain)
                                .padding(.leading, 8)
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                    }
                } else {
                    Spacer()
                }
            }
        }
    }
}
