# Wheelify Developer Guide

**Platform:** macOS 14.0+ (Sonoma+) | **Language:** Swift 5.9+ | **UI:** SwiftUI + AppKit | **Dependencies:** 0 (Pure Apple SDK)

Wheelify is an ultra-fast, kinetic radial workspace and utility launcher for macOS featuring 16 radial tools, Minkowski-dilated cyber glass, live math/unit command bar, and multi-provider AI.

## Quick Start

```bash
./setup.sh                       # One-command build, self-test & bundle Wheelify.app
open ./Wheelify.app              # Run the local application
./setup.sh --install             # Build and install to /Applications/Wheelify.app
```

## Commands

```bash
# Development & Compilation
swift build -c debug             # Fast debug build
swift build -c release           # Optimized release build

# Verification & Smoke Tests
./.build/release/Wheelify --self-test   # Run 56+ assertions (geometry, math, units, UI smoke)

# Application Packaging
./scripts/build_app.sh           # Package and ad-hoc codesign Wheelify.app
./scripts/build_app.sh --install # Build and install to /Applications/Wheelify.app
```

## Architecture

```
Sources/Wheelify/
├── App/          # main.swift, AppDelegate (NSApplication, status item, menus)
├── Core/         # AppSettings, HotKey (Carbon), MouseTrigger (CGEventTap), SelfTests
├── Ring/         # RingController, RingModel, RingGeometry (polar math), RingShapes, RingView
├── Panels/       # FloatingPanel (NSPanel HUDs), Toast notifications
├── Tools/        # Toolbox (RingTool protocol & registry), 16 tool implementations & views
├── Services/     # Services container, Assistant (Claude/OpenAI/Gemini/Ollama), Calculator, Units, Audio
├── Settings/     # SettingsView, WelcomeView, custom shortcuts, radial preferences
└── UI/           # Glass materials, color palettes, Aurora Cyber shaders
```

- **Summon Pipeline:** `HotKey` / `MouseTrigger` triggers `RingController`, which opens `RingPanel` (`.popUpMenu` NSPanel) centered at the mouse cursor.
- **Radial Hit-Testing:** `RingGeometry` converts mouse offsets `(dx, dy)` into polar coordinates (`atan2`), selecting slices in `RingModel`. Outer sweeps expand `childLayout` rings.
- **Execution & Panels:** Releasing the key/click triggers `RingItem.action`. Tools either invoke system actions (screenshots, window snapping) or mount SwiftUI views inside `FloatingPanel`.

## Key Files

| File | Purpose |
|------|---------|
| `Sources/Wheelify/App/AppDelegate.swift` | Global lifecycle, hotkey/mouse monitoring, status bar item |
| `Sources/Wheelify/Ring/RingController.swift` / `RingPanel.swift` | Coordinates HUD window, cursor anchors, sticky mode, inline evaluator |
| `Sources/Wheelify/Ring/RingGeometry.swift` | Polar coordinate math, slice angle mapping, child fan-out layouts |
| `Sources/Wheelify/Ring/RingShapes.swift` | Minkowski-dilated `RoundedSector`, `Annulus`, and `HubPiece` shapes |
| `Sources/Wheelify/Ring/RingView.swift` | Radial HUD SwiftUI layout, cyber telemetry ring, animated sectors |
| `Sources/Wheelify/Tools/Toolbox.swift` | `RingTool` protocol and factory building all 16 radial items + center hub |
| `Sources/Wheelify/Core/AppSettings.swift` | `ToolKind`, `RingStyle` (Aurora, Obsidian, etc.), hotkeys, and defaults |
| `Sources/Wheelify/Services/Services.swift` | Central `@MainActor` dependency injection container |
| `Sources/Wheelify/Services/Assistant.swift` | Multi-provider AI client (Anthropic, OpenAI, Gemini, local Ollama) |
| `Sources/Wheelify/Core/SelfTests.swift` | 56+ automated geometry, math, conversion, and AppKit/SwiftUI smoke tests |

## Configuration & Key Settings

All user preferences persist across sessions in `UserDefaults` (`AppSettings.swift`) with API keys stored in macOS Keychain (`Keychain.swift`):
- **HotKey:** Default `⌥Space` (Option + Space). Configurable in Settings.
- **Mouse Summon:** Off, Middle Click (Wheel), Back Button, Forward Button.
- **AI Keys:** Set in Wheelify Settings > AI Assistant (stored in macOS Keychain under `com.wheelify.assistant.*`).
- **Profiles:** All Tools, Developer, Creator, Productivity.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) for code rules and how to add new radial tools.
