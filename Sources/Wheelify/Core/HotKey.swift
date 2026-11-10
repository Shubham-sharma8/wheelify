import AppKit
import Carbon
import Foundation

public final class HotKey {
    public struct Binding {
        public let id: UInt32
        public var ref: EventHotKeyRef?
        public let onPress: () -> Void
        public let onRelease: (() -> Void)?
    }

    private static var sharedHandlerInstalled = false
    private static var bindings: [UInt32: Binding] = [:]
    private static var nextID: UInt32 = 1

    private var bindingID: UInt32?
    public var onPress: (() -> Void)?
    public var onRelease: (() -> Void)?

    public init() {
        Self.installHandlerIfNeeded()
    }

    deinit {
        unregister()
    }

    public func register(_ combo: KeyCombo) {
        unregister()
        let id = Self.nextID
        Self.nextID += 1

        let hotKeyID = EventHotKeyID(signature: OSType(0x5748_4C59), id: id) // 'WHLY'
        var ref: EventHotKeyRef?
        let status = RegisterEventHotKey(
            combo.keyCode,
            combo.modifiers,
            hotKeyID,
            GetEventDispatcherTarget(),
            0,
            &ref
        )
        if status == noErr {
            bindingID = id
            Self.bindings[id] = Binding(
                id: id,
                ref: ref,
                onPress: { [weak self] in self?.onPress?() },
                onRelease: { [weak self] in self?.onRelease?() }
            )
        }
    }

    public func unregister() {
        guard let id = bindingID else { return }
        if let existing = Self.bindings.removeValue(forKey: id), let ref = existing.ref {
            UnregisterEventHotKey(ref)
        }
        bindingID = nil
    }

    private static func installHandlerIfNeeded() {
        guard !sharedHandlerInstalled else { return }
        sharedHandlerInstalled = true

        var eventTypes = [
            EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed)),
            EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyReleased))
        ]

        InstallEventHandler(
            GetEventDispatcherTarget(),
            { _, event, _ -> OSStatus in
                guard let event else { return noErr }
                var hotKeyID = EventHotKeyID()
                let err = GetEventParameter(
                    event,
                    EventParamName(kEventParamDirectObject),
                    EventParamType(typeEventHotKeyID),
                    nil,
                    MemoryLayout<EventHotKeyID>.size,
                    nil,
                    &hotKeyID
                )
                guard err == noErr, let binding = HotKey.bindings[hotKeyID.id] else {
                    return noErr
                }
                let kind = GetEventKind(event)
                if kind == UInt32(kEventHotKeyPressed) {
                    DispatchQueue.main.async { binding.onPress() }
                } else if kind == UInt32(kEventHotKeyReleased) {
                    DispatchQueue.main.async { binding.onRelease?() }
                }
                return noErr
            },
            2,
            &eventTypes,
            nil,
            nil
        )
    }
}
