import AppKit
import Foundation
import SwiftUI

// MARK: - Toast HUD

@MainActor
public enum Toast {
    public enum Style {
        case success
        case info
        case warning
        case error

        public var symbol: String {
            switch self {
            case .success: return "checkmark.circle.fill"
            case .info: return "sparkles"
            case .warning: return "exclamationmark.triangle.fill"
            case .error: return "xmark.octagon.fill"
            }
        }

        public var color: Color {
            switch self {
            case .success: return Color(red: 0.09, green: 0.52, blue: 0.28)
            case .info: return Color(red: 0.11, green: 0.11, blue: 0.13)
            case .warning: return Color(red: 0.85, green: 0.45, blue: 0.08)
            case .error: return Color(red: 0.78, green: 0.18, blue: 0.22)
            }
        }
    }

    private static var panel: NSPanel?
    private static var hideWorkItem: DispatchWorkItem?

    public static func show(_ message: String, style: Style = .info, duration: TimeInterval = 2.1) {
        hideWorkItem?.cancel()

        let screen = NSScreen.main ?? NSScreen.screens.first
        let vf = screen?.visibleFrame ?? CGRect(x: 0, y: 0, width: 1440, height: 900)
        let size = CGSize(width: 340, height: 52)
        let rect = CGRect(
            x: vf.midX - size.width * 0.5,
            y: vf.maxY - 82,
            width: size.width,
            height: size.height
        )

        let toastPanel: NSPanel
        if let existing = panel {
            toastPanel = existing
        } else {
            let p = NSPanel(
                contentRect: rect,
                styleMask: [.borderless, .nonactivatingPanel],
                backing: .buffered,
                defer: false
            )
            p.isFloatingPanel = true
            p.level = .statusBar
            p.backgroundColor = .clear
            p.isOpaque = false
            p.hasShadow = true
            p.ignoresMouseEvents = true
            p.appearance = NSAppearance(named: .aqua)
            p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
            panel = p
            toastPanel = p
        }

        toastPanel.setFrame(rect, display: true)
        toastPanel.contentView = NSHostingView(rootView: ToastCapsuleView(message: message, style: style))
        toastPanel.orderFrontRegardless()

        let work = DispatchWorkItem {
            Task { @MainActor in
                toastPanel.orderOut(nil)
            }
        }
        hideWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + duration, execute: work)
    }
}

private struct ToastCapsuleView: View {
    let message: String
    let style: Toast.Style

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: style.symbol)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(style.color)

            Text(message)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Color(red: 0.08, green: 0.08, blue: 0.09))
                .lineLimit(1)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(
            Capsule()
                .fill(Color.white.opacity(0.97))
                .overlay(
                    Capsule()
                        .strokeBorder(Color.black.opacity(0.10), lineWidth: 1)
                )
        )
    }
}

// MARK: - AlarmBannerView

public struct AlarmBannerView: View {
    public let title: String
    public let subtitle: String
    public let onDismiss: () -> Void

    @State private var ringing = false

    public init(title: String, subtitle: String, onDismiss: @escaping () -> Void) {
        self.title = title
        self.subtitle = subtitle
        self.onDismiss = onDismiss
    }

    public var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "bell.and.waves.left.and.right.fill")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(Color(red: 0.11, green: 0.11, blue: 0.13))
                .rotationEffect(.degrees(ringing ? 12 : -12))
                .animation(.easeInOut(duration: 0.16).repeatForever(autoreverses: true), value: ringing)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(Color(red: 0.08, green: 0.08, blue: 0.09))
                Text(subtitle)
                    .font(.system(size: 11.5, weight: .regular))
                    .foregroundStyle(Color(red: 0.42, green: 0.42, blue: 0.45))
            }

            Spacer()

            Button("Dismiss", action: onDismiss)
                .buttonStyle(.borderedProminent)
                .tint(Color(red: 0.08, green: 0.08, blue: 0.09))
                .controlSize(.small)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.white.opacity(0.98))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(Color.black.opacity(0.11), lineWidth: 1)
                )
        )
        .onAppear { ringing = true }
    }
}
