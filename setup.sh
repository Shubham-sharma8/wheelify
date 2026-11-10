#!/usr/bin/env bash
set -euo pipefail

# Wheelify — Automated Developer Setup & Build Script
# Usage:
#   ./setup.sh            # Build, self-test, and package Wheelify.app
#   ./setup.sh --install  # Build, self-test, and copy Wheelify.app to /Applications

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT_DIR"

echo "=========================================="
echo "      Wheelify Developer Setup & Build    "
echo "=========================================="
echo ""

# 1. Platform check
if [[ "$OSTYPE" != "darwin"* ]]; then
  echo "❌ Error: Wheelify is a native macOS application requiring macOS 14.0 (Sonoma) or later." >&2
  exit 1
fi

# 2. Check prerequisites
echo "▸ Checking prerequisites…"
if ! command -v swift >/dev/null 2>&1; then
  echo "❌ Error: Swift compiler not found." >&2
  echo "Please install Xcode or Command Line Tools via: xcode-select --install" >&2
  exit 1
fi

SWIFT_VERSION="$(swift --version | head -n 1)"
echo "  ✔ Swift detected: $SWIFT_VERSION"

if ! command -v codesign >/dev/null 2>&1; then
  echo "❌ Error: codesign utility not found." >&2
  exit 1
fi
echo "  ✔ Code signing tool detected"

# 3. Clean stale build artifacts if requested
if [[ "${1:-}" == "--clean" ]]; then
  echo "▸ Cleaning build artifacts…"
  rm -rf .build Wheelify.app
fi

# 4. Build Wheelify in Release mode
echo ""
echo "▸ Compiling Wheelify executable (Release mode)…"
swift build -c release

BIN_PATH="$(swift build -c release --show-bin-path)/Wheelify"
if [[ ! -x "$BIN_PATH" ]]; then
  echo "❌ Error: Expected binary not found at $BIN_PATH" >&2
  exit 1
fi
echo "  ✔ Binary compiled at: $BIN_PATH"

# 5. Run Live Self-Verification Suite
echo ""
echo "▸ Running automated self-tests and geometry verification…"
"$BIN_PATH" --self-test

# 6. Bundle Wheelify.app bundle
echo ""
echo "▸ Assembling macOS application bundle (Wheelify.app)…"
INSTALL_FLAG=""
if [[ "${1:-}" == "--install" ]] || [[ "${2:-}" == "--install" ]]; then
  INSTALL_FLAG="--install"
fi

./scripts/build_app.sh $INSTALL_FLAG

echo ""
echo "=========================================="
echo "          ✔ Wheelify Setup Complete!      "
echo "=========================================="
echo ""
echo "Application bundle created at: $ROOT_DIR/Wheelify.app"
if [[ -n "$INSTALL_FLAG" ]]; then
  echo "Installed to: /Applications/Wheelify.app"
  echo "Launch from Spotlight, Launchpad, or run:"
  echo "  open /Applications/Wheelify.app"
else
  echo "To launch your local build directly:"
  echo "  open ./Wheelify.app"
  echo ""
  echo "To install to /Applications/Wheelify.app, run:"
  echo "  ./setup.sh --install"
  echo "  # or: ./scripts/build_app.sh --install"
fi
echo ""
echo "Summon hotkey default: ⌥Space (Option + Space)"
echo "Using Claude Code? See CLAUDE.md for full context and architecture details."
