import AppKit
import ApplicationServices
import Combine
import CoreAudio
import Foundation

// MARK: - VolumeService

@MainActor
public final class VolumeService: ObservableObject {
    @Published public private(set) var volume: Double = 0.5
    @Published public private(set) var isMuted: Bool = false

    public init() {
        refresh()
    }

    public func refresh() {
        if let dev = defaultOutputDevice() {
            var vol = Float32(0.5)
            var size = UInt32(MemoryLayout<Float32>.size)
            var addr = AudioObjectPropertyAddress(
                mSelector: kAudioDevicePropertyVolumeScalar,
                mScope: kAudioDevicePropertyScopeOutput,
                mElement: kAudioObjectPropertyElementMain
            )
            if AudioObjectHasProperty(dev, &addr),
               AudioObjectGetPropertyData(dev, &addr, 0, nil, &size, &vol) == noErr {
                volume = Double(vol).clamped(to: 0.0...1.0)
                return
            }
        }
    }

    public func setVolume(_ newValue: Double) {
        let clamped = newValue.clamped(to: 0.0...1.0)
        volume = clamped
        isMuted = (clamped <= 0.001)

        if let dev = defaultOutputDevice() {
            var vol = Float32(clamped)
            let size = UInt32(MemoryLayout<Float32>.size)
            var addr = AudioObjectPropertyAddress(
                mSelector: kAudioDevicePropertyVolumeScalar,
                mScope: kAudioDevicePropertyScopeOutput,
                mElement: kAudioObjectPropertyElementMain
            )
            if AudioObjectHasProperty(dev, &addr),
               AudioObjectSetPropertyData(dev, &addr, 0, nil, size, &vol) == noErr {
                return
            }
        }

        // AppleScript fallback for multi-channel / Bluetooth output devices
        let pct = Int((clamped * 100).rounded())
        let script = "set volume output volume \(pct)"
        DispatchQueue.global(qos: .userInteractive).async {
            var err: NSDictionary?
            NSAppleScript(source: script)?.executeAndReturnError(&err)
        }
    }

    public func toggleMute() {
        isMuted.toggle()
        let script = "set volume output muted \(isMuted ? "true" : "false")"
        DispatchQueue.global(qos: .userInteractive).async {
            var err: NSDictionary?
            NSAppleScript(source: script)?.executeAndReturnError(&err)
        }
        Toast.show(isMuted ? "Audio Muted" : "Audio Unmuted", style: .info)
    }

    private func defaultOutputDevice() -> AudioDeviceID? {
        var deviceID = AudioDeviceID(0)
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        var addr = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        let status = AudioObjectGetPropertyData(
            AudioObjectID(kAudioObjectSystemObject),
            &addr,
            0,
            nil,
            &size,
            &deviceID
        )
        return status == noErr ? deviceID : nil
    }
}

// MARK: - NowPlaying & NowPlayingCenter

@MainActor
public final class NowPlaying: ObservableObject {
    public struct Track: Equatable {
        public let title: String
        public let artist: String
        public let isPlaying: Bool
        public let appName: String
    }

    public enum MediaCommand {
        case previous
        case playPause
        case next
    }

    @Published public private(set) var currentTrack: Track?

    public init() {}

    public func refresh() {
        let running = NSWorkspace.shared.runningApplications
        let musicRunning = running.contains { $0.bundleIdentifier == "com.apple.Music" }
        let spotifyRunning = running.contains { $0.bundleIdentifier == "com.spotify.client" }

        guard musicRunning || spotifyRunning else {
            currentTrack = nil
            return
        }

        let targetApp = spotifyRunning ? "Spotify" : "Music"
        let scriptSource = """
        tell application "\(targetApp)"
            if player state is playing or player state is paused then
                set tName to name of current track
                set tArtist to artist of current track
                set pState to (player state is playing)
                return {tName, tArtist, pState}
            end if
        end tell
        """

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            var err: NSDictionary?
            guard let desc = NSAppleScript(source: scriptSource)?.executeAndReturnError(&err),
                  desc.numberOfItems >= 3,
                  let title = desc.atIndex(1)?.stringValue,
                  let artist = desc.atIndex(2)?.stringValue else {
                Task { @MainActor in self?.currentTrack = nil }
                return
            }
            let isPlaying = desc.atIndex(3)?.booleanValue ?? false
            let track = Track(
                title: title,
                artist: artist,
                isPlaying: isPlaying,
                appName: targetApp
            )
            Task { @MainActor in
                self?.currentTrack = track
            }
        }
    }

    public func send(_ command: MediaCommand) {
        let appName = currentTrack?.appName ?? "Music"
        let cmdStr: String = {
            switch command {
            case .previous: return "previous track"
            case .playPause: return "playpause"
            case .next: return "next track"
            }
        }()
        let script = "tell application \"\(appName)\" to \(cmdStr)"
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            var err: NSDictionary?
            NSAppleScript(source: script)?.executeAndReturnError(&err)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                self?.refresh()
            }
        }
    }
}

@MainActor
public enum NowPlayingCenter {
    public static func makeItem(nowPlaying: NowPlaying) -> RingItem? {
        guard let track = nowPlaying.currentTrack else { return nil }
        let controls: [RingItem] = [
            RingItem(
                id: "media.prev",
                title: "Previous",
                detail: track.title,
                icon: .symbol("backward.fill")
            ) { _ in
                nowPlaying.send(.previous)
            },
            RingItem(
                id: "media.playPause",
                title: track.isPlaying ? "Pause" : "Play",
                detail: track.title,
                icon: .symbol(track.isPlaying ? "pause.fill" : "play.fill")
            ) { _ in
                nowPlaying.send(.playPause)
            },
            RingItem(
                id: "media.next",
                title: "Next",
                detail: track.title,
                icon: .symbol("forward.fill")
            ) { _ in
                nowPlaying.send(.next)
            }
        ]
        return RingItem(
            id: "hub.nowPlaying",
            title: track.title,
            detail: track.artist,
            icon: .symbol("music.note"),
            hubControls: controls
        )
    }
}

// MARK: - ScreenCapture

@MainActor
public enum ScreenCapture {
    public enum Shot: String, CaseIterable {
        case region
        case window
        case screen

        public var title: String {
            switch self {
            case .region: return "Capture Region"
            case .window: return "Capture Window"
            case .screen: return "Full Screen"
            }
        }

        public var symbol: String {
            switch self {
            case .region: return "viewfinder.rectangular"
            case .window: return "macwindow"
            case .screen: return "rectangle.inset.filled"
            }
        }
    }

    private static var recordingProcess: Process?
    private static var lastRecordingURL: URL?

    public static var isRecording: Bool {
        recordingProcess?.isRunning == true
    }

    public static func capture(_ shot: Shot, settings: AppSettings) {
        var args = ["-c"] // Copy to clipboard
        switch shot {
        case .region: args.append("-i")
        case .window: args.append(contentsOf: ["-i", "-w"])
        case .screen: break
        }

        var fileURL: URL?
        if settings.saveScreenshotsToFile {
            let fmt = DateFormatter()
            fmt.dateFormat = "yyyy-MM-dd HH.mm.ss"
            let url = settings.captureFolder.appendingPathComponent("Wheelify Shot \(fmt.string(from: Date())).png")
            args.append(url.path)
            fileURL = url
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
            let proc = Process()
            proc.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
            proc.arguments = args
            proc.terminationHandler = { p in
                guard p.terminationStatus == 0 else { return }
                Task { @MainActor in
                    if let fileURL {
                        Toast.show("Saved & copied (\(fileURL.lastPathComponent))", style: .success)
                    } else {
                        Toast.show("Screenshot copied to clipboard", style: .success)
                    }
                }
            }
            try? proc.run()
        }
    }

    public static func startRecording(withMic: Bool, settings: AppSettings) {
        if isRecording {
            stopRecording()
            return
        }

        let fmt = DateFormatter()
        fmt.dateFormat = "yyyy-MM-dd HH.mm.ss"
        let outURL = settings.captureFolder.appendingPathComponent("Wheelify Recording \(fmt.string(from: Date())).mov")
        lastRecordingURL = outURL

        var args = ["-v"]
        if withMic {
            args.append("-g")
        }
        args.append(outURL.path)

        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
        proc.arguments = args
        proc.terminationHandler = { _ in
            Task { @MainActor in
                recordingProcess = nil
                Toast.show("Recording saved to \(outURL.lastPathComponent)", style: .success)
            }
        }
        do {
            try proc.run()
            recordingProcess = proc
            Toast.show("Screen recording started (trigger again to stop)", style: .info)
        } catch {
            Toast.show("Failed to start screen recording", style: .error)
        }
    }

    public static func stopRecording() {
        guard let proc = recordingProcess, proc.isRunning else { return }
        proc.interrupt()
        recordingProcess = nil
    }
}

// MARK: - WindowSnapper (Enhanced with Quarters & Almost-Maximize)

@MainActor
public enum WindowSnapper {
    public enum Placement: String, CaseIterable, Identifiable {
        case leftHalf
        case rightHalf
        case topHalf
        case bottomHalf
        case topLeft
        case topRight
        case bottomLeft
        case bottomRight
        case almostMaximize
        case maximize
        case center
        case nextDisplay

        public var id: String { rawValue }

        public var title: String {
            switch self {
            case .leftHalf: return "Left Half"
            case .rightHalf: return "Right Half"
            case .topHalf: return "Top Half"
            case .bottomHalf: return "Bottom Half"
            case .topLeft: return "Top Left"
            case .topRight: return "Top Right"
            case .bottomLeft: return "Bottom Left"
            case .bottomRight: return "Bottom Right"
            case .almostMaximize: return "90% Stage"
            case .maximize: return "Maximize"
            case .center: return "Center"
            case .nextDisplay: return "Next Display"
            }
        }

        public var symbol: String {
            switch self {
            case .leftHalf: return "rectangle.lefthalf.inset.filled"
            case .rightHalf: return "rectangle.righthalf.inset.filled"
            case .topHalf: return "rectangle.tophalf.inset.filled"
            case .bottomHalf: return "rectangle.bottomhalf.inset.filled"
            case .topLeft: return "rectangle.inset.topleft.filled"
            case .topRight: return "rectangle.inset.topright.filled"
            case .bottomLeft: return "rectangle.inset.bottomleft.filled"
            case .bottomRight: return "rectangle.inset.bottomright.filled"
            case .almostMaximize: return "rectangle.center.inset.filled"
            case .maximize: return "arrow.up.left.and.arrow.down.right"
            case .center: return "viewfinder"
            case .nextDisplay: return "display.2"
            }
        }
    }

    public static func snap(_ placement: Placement, app: NSRunningApplication?) {
        guard AXIsProcessTrusted() else {
            let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
            AXIsProcessTrustedWithOptions(opts)
            Toast.show("Grant Accessibility permission to snap windows", style: .warning)
            return
        }

        guard let pid = app?.processIdentifier else { return }
        let axApp = AXUIElementCreateApplication(pid)
        var focusedWindow: CFTypeRef?
        guard AXUIElementCopyAttributeValue(axApp, kAXFocusedWindowAttribute as CFString, &focusedWindow) == .success,
              let winRef = focusedWindow else {
            Toast.show("No active window to snap", style: .warning)
            return
        }
        let axWin = winRef as! AXUIElement

        let screens = NSScreen.screens
        guard let currentScreen = NSScreen.main ?? screens.first,
              let primaryScreen = screens.first else {
            return
        }

        var targetScreen = currentScreen
        if placement == .nextDisplay, screens.count > 1,
           let idx = screens.firstIndex(of: currentScreen) {
            targetScreen = screens[(idx + 1) % screens.count]
        }

        let vf = targetScreen.visibleFrame
        // Convert AppKit bottom-left screen coordinates to Quartz top-left coordinates
        let primaryHeight = primaryScreen.frame.height
        let screenTopY = primaryHeight - vf.maxY
        let screenX = vf.minX
        let w = vf.width
        let h = vf.height

        let targetRect: CGRect = {
            switch placement {
            case .leftHalf:
                return CGRect(x: screenX, y: screenTopY, width: w * 0.5, height: h)
            case .rightHalf:
                return CGRect(x: screenX + w * 0.5, y: screenTopY, width: w * 0.5, height: h)
            case .topHalf:
                return CGRect(x: screenX, y: screenTopY, width: w, height: h * 0.5)
            case .bottomHalf:
                return CGRect(x: screenX, y: screenTopY + h * 0.5, width: w, height: h * 0.5)
            case .topLeft:
                return CGRect(x: screenX, y: screenTopY, width: w * 0.5, height: h * 0.5)
            case .topRight:
                return CGRect(x: screenX + w * 0.5, y: screenTopY, width: w * 0.5, height: h * 0.5)
            case .bottomLeft:
                return CGRect(x: screenX, y: screenTopY + h * 0.5, width: w * 0.5, height: h * 0.5)
            case .bottomRight:
                return CGRect(x: screenX + w * 0.5, y: screenTopY + h * 0.5, width: w * 0.5, height: h * 0.5)
            case .almostMaximize:
                let cw = w * 0.90
                let ch = h * 0.90
                return CGRect(x: screenX + (w - cw) * 0.5, y: screenTopY + (h - ch) * 0.5, width: cw, height: ch)
            case .maximize, .nextDisplay:
                return CGRect(x: screenX, y: screenTopY, width: w, height: h)
            case .center:
                let cw = min(w * 0.72, 1180)
                let ch = min(h * 0.78, 820)
                return CGRect(x: screenX + (w - cw) * 0.5, y: screenTopY + (h - ch) * 0.5, width: cw, height: ch)
            }
        }()

        var pt = targetRect.origin
        var sz = targetRect.size
        if let posVal = AXValueCreate(.cgPoint, &pt) {
            AXUIElementSetAttributeValue(axWin, kAXPositionAttribute as CFString, posVal)
        }
        if let sizeVal = AXValueCreate(.cgSize, &sz) {
            AXUIElementSetAttributeValue(axWin, kAXSizeAttribute as CFString, sizeVal)
        }
        Toast.show("Snapped: \(placement.title)", style: .info)
    }
}
