# Contributing to Wheelify

Thank you for your interest in contributing to Wheelify! Wheelify is designed to be blazingly fast, visually stunning, and rock-solid on macOS.

---

## Code of Conduct & Principles

1. **Zero External Dependencies:** Wheelify relies purely on the Apple SDK (`AppKit`, `SwiftUI`, `Combine`, `Carbon`, `ApplicationServices`, `AVFoundation`, `CoreAudio`, `EventKit`, `Security`, `UserNotifications`). We do not take on external Swift Packages to keep binary size tiny, compile times instantaneous, and security surface minimal.
2. **Main Thread Safety:** All UI state, Ring controller logic, and toolbox operations are isolated with `@MainActor`.
3. **Immutability & Predictability:** Keep data models immutable wherever possible, returning fresh copies with modifications.
4. **Haptic & Kinetic Polish:** Radial interactions should feel physical and snappy. Respect user settings for haptics, dial speed, and HUD scale.

---

## Development Setup

### Prerequisites
- macOS 14.0 (Sonoma) or later
- Xcode 15+ or Command Line Tools (`xcode-select --install`)
- Swift 5.9 or later

### Quick Bootstrap
```bash
git clone https://github.com/your-org/wheelify.git
cd wheelify
./setup.sh
```

---

## Architecture Overview

```
Sources/Wheelify/
├── App/          # Application entry point, NSApplicationDelegate, status bar menu
├── Core/         # AppSettings, HotKey (Carbon), MouseTrigger (CGEventTap), SelfTests
├── Ring/         # Radial HUD controller, RingModel, polar RingGeometry, RingShapes, RingView
├── Panels/       # FloatingPanel (translucent non-activating NSPanel HUDs), Toast notifications
├── Tools/        # Toolbox protocol, radial item builders, and panel tool views
├── Services/     # Dependency injection container, AI assistant, calculator, units, audio, clipboard
├── Settings/     # User preferences, keyboard shortcuts, mouse triggers, workspace profiles
└── UI/           # Aurora Cyber glass shaders, materials, and color tokens
```

---

## How to Add a New `RingTool`

Adding a new tool to Wheelify's radial wheel takes 4 structured steps:

### Step 1: Register in `ToolKind` (`Sources/Wheelify/Core/AppSettings.swift`)

Add your tool to the `ToolKind` enum and provide its title, subtitle, SF Symbol, and radial accent color:

```swift
public enum ToolKind: String, CaseIterable, Codable, Identifiable {
    // ... existing tools
    case myTool

    public var title: String {
        switch self {
        // ...
        case .myTool: return "My Tool"
        }
    }

    public var subtitle: String {
        switch self {
        // ...
        case .myTool: return "Description of what My Tool does"
        }
    }

    public var symbol: String {
        switch self {
        // ...
        case .myTool: return "hammer.fill" // Any valid SF Symbol
        }
    }

    public var accentColor: Color {
        switch self {
        // ...
        case .myTool: return Color(red: 0.35, green: 0.85, blue: 0.45)
        }
    }
}
```

If appropriate, also include `.myTool` in one or more default `WorkspaceProfile` presets (e.g. `.developer`, `.creator`, `.productivity`).

### Step 2: Implement the `RingTool` Protocol (`Sources/Wheelify/Tools/`)

Create or update a file in `Sources/Wheelify/Tools/` (for example, `MyTool.swift` or inside an existing tool group). Implement `RingTool`:

```swift
import AppKit
import SwiftUI

@MainActor
public struct MyTool: RingTool {
    public let services: Services

    public init(services: Services) {
        self.services = services
    }

    public func makeItem() -> RingItem {
        // Optional outer child fan-out buttons
        let children: [RingItem] = [
            RingItem(
                id: "myTool.subAction",
                title: "Quick Action",
                detail: "Child button detail",
                icon: .symbol("bolt.fill"),
                accentColor: ToolKind.myTool.accentColor
            ) { _ in
                // Action executed on selection
                Toast.show("Action executed!", style: .success)
            }
        ]

        return RingItem(
            id: ToolKind.myTool.rawValue,
            title: ToolKind.myTool.title,
            detail: "Primary detail label",
            icon: .symbol(ToolKind.myTool.symbol),
            accentColor: ToolKind.myTool.accentColor,
            children: children
        ) { context in
            // Primary action when slice is selected directly
            // Either trigger an immediate action or show a floating panel:
            // services.panels.showMyToolPanel()
        }
    }
}
```

### Step 3: Register in `Toolbox.swift` (`Sources/Wheelify/Tools/Toolbox.swift`)

Update `Toolbox.makeTool(for:)`:

```swift
public func makeTool(for kind: ToolKind) -> RingTool {
    switch kind {
    // ... existing tools
    case .myTool:
        return MyTool(services: services)
    }
}
```

### Step 4: Add Automated Verification to `SelfTests.swift`

Add smoke assertions in `Sources/Wheelify/Core/SelfTests.swift` to ensure your new tool builds, renders, and responds to radial selection.

Run verification:
```bash
swift build -c release
./.build/release/Wheelify --self-test
```

---

## Pull Request Guidelines

1. **Branch Naming:** `feat/feature-name`, `fix/bug-description`, `docs/doc-update`.
2. **Commit Messages:** Follow [Conventional Commits](https://www.conventionalcommits.org/):
   - `feat: add quick timer presets to Clock tool`
   - `fix: correct angle wrap-around in RingGeometry.nearestIndex`
   - `docs: update CONTRIBUTING.md`
3. **Tests Must Pass:** Ensure `./.build/release/Wheelify --self-test` passes with 0 failures before opening your PR.
4. **No Secrets / Local Paths:** Never commit hardcoded API keys, test tokens, or local filesystem paths.

---

## Working with Claude Code

Wheelify includes a tailored [CLAUDE.md](CLAUDE.md) file providing full repository context, architectures, key files, and copy-pasteable build commands. Start Claude Code in the repository root:

```bash
claude
```
