<p align="center">
  <img src="Resources/WheelifyLogo.png" alt="Wheelify Logo" width="148" />
</p>

<h1 align="center">Wheelify</h1>

<p align="center">
  <strong>The Kinetic Radial Workspace & Utility Wheel for macOS</strong>
</p>

<p align="center">
  <a href="#features">Features</a> •
  <a href="#quick-start">Quick Start</a> •
  <a href="#radial-tools">16 Radial Tools</a> •
  <a href="#architecture">Architecture</a> •
  <a href="#usage-guide">Usage Guide</a> •
  <a href="#contributing">Contributing</a> •
  <a href="#license">License</a>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/platform-macOS%2014.0%2B-blue?style=flat-square" alt="macOS 14.0+" />
  <img src="https://img.shields.io/badge/Swift-5.9%2B-orange?style=flat-square&logo=swift" alt="Swift 5.9+" />
  <img src="https://img.shields.io/badge/framework-SwiftUI%20%2B%20AppKit-purple?style=flat-square" alt="SwiftUI + AppKit" />
  <img src="https://img.shields.io/badge/dependencies-0%20(Pure%20Apple%20SDK)-success?style=flat-square" alt="Zero Dependencies" />
  <img src="https://img.shields.io/badge/license-MIT-green?style=flat-square" alt="MIT License" />
</p>

---

## Overview

**Wheelify** transforms your Mac workflow into a high-speed, kinetic radial console. Summoned instantly under your mouse cursor with a global hotkey or dedicated mouse button, Wheelify gives you muscle-memory access to clipboard history, window snapping, scientific math, unit conversion, color sampling, screen capture, and multi-provider AI — without ever leaving your active application.

Built in 100% native Swift, SwiftUI, and AppKit with **zero third-party dependencies**, Wheelify launches instantly, stays out of your Dock, and animates at a buttery-smooth 120 FPS ProMotion refresh rate.

---

## Features

- **Liquid Glass & Cyber-Glass Telemetry HUD:** Custom Minkowski-dilated rounded arc sectors, refractive macOS Liquid Glass with specular prism rim highlights, dynamic backdrop blur, and live telemetry dials. Choose between 7 handcrafted themes (*Liquid Glass*, *Aurora Cyber*, *Obsidian Stealth*, *Frosted HUD*, *Solaris Studio*, *Daylight Glass*, and *Custom Tint*) from Settings or directly from the header of any open tool window.
- **Inline Radial Command Bar:** Type directly while the wheel is open to fuzzy-filter tools, evaluate complex scientific math (e.g. `2^10 * 3.14` or `sqrt(144) + 5!`), or compute natural-language unit conversions (`100 km to mi`, `2048 MB to GB`, `100 USD to EUR`). Press `⏎` (Return) to instantly copy the answer.
- **16 Integrated Productivity Tools:** Comprehensive radial utilities designed for developers, creators, and power users.
- **Multi-Provider AI Assistant (Latest Frontier Models):** Query Anthropic Claude (`Claude Opus 5.5`, `Claude Sonnet 5.5`, `Claude Fable 5.2`, `Claude Haiku 5.5`), OpenAI (`GPT-6 Astra`, `GPT-6 Astra Pro`, `GPT-6.1 Sol`, `GPT-6.1 Terra`, `GPT-6 Luna`), Google Gemini (`Gemini 4 Argon`, `Gemini 3.8 Flash`, `Gemini 3.7 Flash`), or run local/open-weight models with Ollama (`qwen3.5`, `gemma4`, `gpt-oss:20b`, `qwen3-coder:30b`, `deepseek-r1:8b`, `kimi-k3.1-pro`). Keys are stored securely in macOS Keychain.
- **Kinetic Radial Controls:** Outer child fan-out bands expand on hover, featuring radial arc sliders for system audio output level and one-click actions.
- **Ambient Now Playing Center:** Center hub displays live media track info, artist name, and play/pause/skip controls synced with macOS Media Remote.
- **Dual Invocation Engine:** Hold-and-release flick mode for pure muscle memory, or quick-tap for sticky mode. Trigger via configurable global keyboard shortcuts or mouse buttons (Middle Wheel, Back, Forward).

---

## 16 Radial Tools

| Tool | Symbol | Capabilities |
|------|--------|--------------|
| **Clipboard** | `doc.on.clipboard.fill` | History list, search, pinned clips, hex color swatches, Base64 & text transforms |
| **Calculator** | `function` | Scientific arithmetic, parentheses, powers, factorials, trig, hex/bin programmer readout |
| **Clock** | `timer` | Radial timer, stopwatch, Pomodoro cycle counter & quick alarms |
| **Notes** | `note.text` | Instant markdown scratchpad with pin/unpin and full-text search |
| **Screenshot** | `camera.viewfinder` | Interactive region capture, window snap, or full-display capture to clipboard |
| **To-Do** | `checklist` | Quick task manager with priority tags, strike-through, and batch clear |
| **Links** | `link` | Bookmark launcher with automatic title scraping and default browser open |
| **Volume** | `speaker.wave.3.fill` | Radial arc slider for system audio output level and instant mute toggle |
| **Ask AI** | `sparkles` | Multi-turn streaming assistant supporting Claude, OpenAI, Gemini, and local Ollama |
| **Reminders** | `bell.badge.fill` | EventKit synchronization with native Apple Reminders and quick scheduling |
| **Voice Memo** | `waveform.circle.fill` | One-click audio recording with live waveform visualizer and playback |
| **Screen Record** | `record.circle` | Screen video capture with optional microphone narration |
| **Converter** | `arrow.left.arrow.right.circle.fill` | Natural language units (length, mass, data, temperature, time) & live FX currency |
| **Apps** | `square.grid.2x2.fill` | Radial launcher fan-out for pinned favorite macOS applications |
| **Windows** | `macwindow.on.rectangle` | Instant window snapper: halves, quarters, almost-maximize, center, multi-display |
| **Color Picker** | `eyedropper.halffull` | Magnified screen sampler with automatic copy in HEX, RGB, HSL, or SwiftUI format |

---

## Quick Start

### Prerequisites
- macOS 14.0 (Sonoma) or newer
- Swift 5.9+ (included with Xcode or Command Line Tools: `xcode-select --install`)

### One-Command Setup

```bash
git clone https://github.com/Shubham-sharma8/wheelify.git
cd wheelify
./setup.sh
```

`setup.sh` automatically compiles the binary in release mode, runs the live 56-test self-verification suite, and packages `Wheelify.app`.

To install directly to `/Applications`:
```bash
./setup.sh --install
```

### Open in Xcode (Sign, Run & Test)
```bash
open Wheelify.xcodeproj
```
Select the **Wheelify** scheme in Xcode to build, debug, sign with your Apple Developer team in **Signing & Capabilities**, or run the XCTest suite (`⌘U`).

---

## Manual Build & Packaging

Wheelify uses the standard Swift Package Manager build toolchain:

```bash
# Build release binary
swift build -c release

# Run self-test smoke suite
./.build/release/Wheelify --self-test

# Bundle and ad-hoc sign macOS application
./scripts/build_app.sh

# Install to /Applications
./scripts/build_app.sh --install
```

---

## Usage Guide

### Summoning the Radial Wheel

| Method | Action |
|--------|--------|
| **Hold & Release (Flick)** | Hold `⌥Space` (Option + Space) or mouse trigger, flick your cursor toward any slice or child button, and release. The selected action executes instantly. |
| **Quick Tap (Sticky Mode)** | Tap `⌥Space` quickly (< 230ms). The wheel remains pinned on screen until you click a tool, press `Esc`, or click outside. |
| **Mouse Trigger** | Enable Middle Click, Back Button, or Forward Button in *Wheelify Settings > General* to summon the wheel entirely with your mouse. |

### Keyboard Shortcuts Inside the Wheel

- **`1` – `8`**: Instantly execute slice 1 through 8 on the current page.
- **`←` / `→` or Scroll Wheel**: Turn between radial pages (supports up to 16 tools across 2 pages).
- **Type any letters**: Activates the Inline Radial Filter to quickly find a tool by name.
- **Type any expression** (e.g. `128 * 16` or `50 f to c`): Live evaluation displays immediately in the radial command bar. Press `⏎` (Return) to copy the answer.
- **`Esc`**: Dismiss the wheel without taking an action.

---

## Architecture

Wheelify is engineered with clean separation of concerns and thread-safe `@MainActor` isolation:

```
Sources/Wheelify/
├── App/
│   ├── main.swift              # Command line argument routing (--self-test) & app bootstrap
│   └── AppDelegate.swift       # Global lifecycle, Carbon hotkeys, mouse event tap, status item
├── Core/
│   ├── AppSettings.swift       # ToolKind, RingStyle, ToolProfiles, persistence in UserDefaults
│   ├── HotKey.swift            # Carbon RegisterEventHotKey wrapper
│   ├── MouseTrigger.swift      # CGEventTap monitoring for middle/extra mouse buttons
│   ├── Keychain.swift          # Secure macOS Keychain storage for AI API keys
│   └── SelfTests.swift         # 56+ assertions verifying geometry, math, conversion, and UI
├── Ring/
│   ├── RingGeometry.swift      # Polar coordinates, angle conversions, hit-testing, child fan-out
│   ├── RingShapes.swift        # Minkowski-dilated RoundedSector, Annulus, and HubPiece shapes
│   ├── RingModel.swift         # Pagination, selection state, inline evaluation, slider progress
│   ├── RingPanel.swift         # Non-activating floating NSPanel positioned at mouse coordinates
│   └── RingView.swift          # Primary SwiftUI radial HUD, cyber glass shaders, telemetry dials
├── Panels/
│   ├── FloatingPanel.swift     # Reusable lightweight HUD panels for tools (Notes, Clipboard, etc.)
│   └── Toast.swift             # Non-intrusive HUD notification banners
├── Tools/
│   ├── Toolbox.swift           # RingTool protocol & factory for all 16 radial tools
│   ├── ClipboardAndNotesViews.swift
│   ├── CalculatorAndUnitsViews.swift
│   ├── ClockAndProductivityViews.swift
│   └── AskAndVoiceViews.swift
├── Services/
│   ├── Services.swift          # Central dependency injection container
│   ├── Assistant.swift         # Claude, OpenAI, Gemini & Ollama streaming REST clients
│   ├── Calculator.swift        # Shunting-yard expression evaluator with scientific functions
│   ├── Units.swift             # Unit conversion engine & currency exchange
│   ├── ClipboardStore.swift    # Background pasteboard observer & transforms
│   └── SystemServices.swift    # Volume, WindowSnapper, ScreenCapture, NowPlaying
├── Settings/
│   └── SettingsView.swift      # Multi-tab preferences window (General, Tools, AI, Profiles)
└── UI/
    └── Glass.swift             # Translucent background materials and radial color tokens
```

---

## Using with Claude Code

This repository includes a dedicated `CLAUDE.md` providing Claude Code with architectural context, file maps, and verified commands:

```bash
claude    # Start Claude Code — reads CLAUDE.md automatically
```

---

## Contributing

Contributions are warmly welcome! Please see [CONTRIBUTING.md](CONTRIBUTING.md) for code conventions, architecture guidelines, and a step-by-step tutorial on adding new radial tools.

---

## License

Wheelify is released under the **MIT License**. See [LICENSE](LICENSE) for full details.

---

## Official Website & Cogify Ecosystem

- **Official Product Page:** [Wheelify — 16-Tool Radial Command Workspace for macOS](https://cogify.me/wheelify)
- **All 22 Free Cogify Apps:** [cogify.me/products](https://cogify.me/products) · [cogify.me](https://cogify.me)
