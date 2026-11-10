import AppKit
import ApplicationServices
import Foundation

public final class MouseTrigger {
    private var tap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private var buttonNumber: Int64?

    public var onPress: (() -> Void)?
    public var onRelease: (() -> Void)?

    public var isWorking: Bool {
        buttonNumber == nil || tap != nil
    }

    public init() {}

    deinit {
        stop()
    }

    public func setButton(_ trigger: MouseButtonTrigger) {
        stop()
        guard let btn = trigger.buttonNumber else {
            buttonNumber = nil
            return
        }
        buttonNumber = btn
        start()
    }

    private func start() {
        guard tap == nil, buttonNumber != nil else { return }

        let mask = (1 << CGEventType.otherMouseDown.rawValue) | (1 << CGEventType.otherMouseUp.rawValue)
        let refcon = Unmanaged.passUnretained(self).toOpaque()

        guard let createdTap = CGEvent.tapCreate(
            tap: .cghidEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: CGEventMask(mask),
            callback: { _, type, event, userInfo -> Unmanaged<CGEvent>? in
                guard let userInfo else { return Unmanaged.passUnretained(event) }
                let instance = Unmanaged<MouseTrigger>.fromOpaque(userInfo).takeUnretainedValue()
                return instance.handle(type: type, event: event)
            },
            userInfo: refcon
        ) else {
            return
        }

        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, createdTap, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: createdTap, enable: true)

        self.tap = createdTap
        self.runLoopSource = source
    }

    public func stop() {
        if let tap {
            CGEvent.tapEnable(tap: tap, enable: false)
            CFMachPortInvalidate(tap)
        }
        if let runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), runLoopSource, .commonModes)
        }
        tap = nil
        runLoopSource = nil
    }

    private func handle(type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let tap {
                CGEvent.tapEnable(tap: tap, enable: true)
            }
            return Unmanaged.passUnretained(event)
        }

        guard let targetButton = buttonNumber else {
            return Unmanaged.passUnretained(event)
        }

        let eventButton = event.getIntegerValueField(.mouseEventButtonNumber)
        guard eventButton == targetButton else {
            return Unmanaged.passUnretained(event)
        }

        if type == .otherMouseDown {
            DispatchQueue.main.async { [weak self] in
                self?.onPress?()
            }
            return nil
        } else if type == .otherMouseUp {
            DispatchQueue.main.async { [weak self] in
                self?.onRelease?()
            }
            return nil
        }

        return Unmanaged.passUnretained(event)
    }
}
