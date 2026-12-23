# Veil 👁️‍🗨️

A macOS menu-bar assistant that **reads your screen**, sends it to a vision
model (**OpenAI** or **Gemini**), and answers questions about what you're
looking at — from a floating window that is **excluded from screen
recording and remote screen-sharing**.

> A small, dependency-free demo of ScreenCaptureKit, the
> `NSWindow.sharingType` privacy API, Carbon global hotkeys, Keychain
> storage, and multi-provider LLM integration. Fork it and build on it.

---

## What it does

- **⌘⇧Space** anywhere toggles a translucent overlay.
- Type a question → Veil grabs a screenshot of the active display
  (excluding its own window) and asks your chosen model.
- The overlay floats over everything and follows you across Spaces.
- The overlay does **not** appear in screenshots, QuickTime recordings,
  or Zoom / Teams / Meet / Screen Sharing sessions.

## Why you'd want a window hidden from capture

The point isn't secrecy for its own sake — it's keeping *your* stuff out
of a shared frame. Real uses:

- A private notes / AI pane that stays invisible while you **screen-share
  on a call** or present to a room.
- A **support or sales rep** keeping an internal cheat-sheet up during a
  customer screen-share.
- Debugging or demoing while recording, without your helper window
  cluttering the capture.
- An **accessibility** overlay that shouldn't be baked into recordings.

## How the "invisible to capture" part works

One AppKit property does the heavy lifting, in `OverlayPanel.swift`:

```swift
self.sharingType = .none
```

macOS still composites the window to your **physical display**, but the
WindowServer refuses to include its pixels in any capture pipeline — the
same mechanism password managers use to keep vaults out of recordings.
Meanwhile `ScreenCaptureService` captures the rest of the screen and
*excludes this app's own windows* via `SCContentFilter`, so the model
sees what's behind the overlay, never the overlay itself.

### Honest limitations

- It blocks **software** capture. A phone camera or a hardware HDMI
  capture card pointed at the panel still sees it — those read the
  physical output, not the compositor.
- It relies on the other tool using Apple's capture APIs. The common
  ones (Zoom, Teams, Meet, Screen Sharing) do.
- `sharingType = .none` and `SCScreenshotManager` require **macOS 14+**.

## Scope

This is a **personal, on-your-own-machine** tool for your own work. It is
**not** built to defeat exam proctoring, lockdown browsers, or any
supervised/monitored environment, and pull requests aimed at that will be
declined — using a hidden aid in those settings violates their rules.

## Project layout

```
Veil/
├── project.yml                     # XcodeGen spec
├── LICENSE
└── Veil/
    ├── VeilApp.swift               # @main + AppDelegate; owns the panel
    ├── OverlayPanel.swift          # capture-excluded NSPanel
    ├── ScreenCaptureService.swift  # ScreenCaptureKit one-shot capture
    ├── AIService.swift             # OpenAI + Gemini vision clients
    ├── AppState.swift              # settings + transcript (ObservableObject)
    ├── ContentView.swift           # SwiftUI chat + settings UI
    ├── HotKeyManager.swift         # Carbon global hotkey (no a11y needed)
    ├── KeychainStore.swift         # API keys in the macOS Keychain
    ├── Info.plist                  # LSUIElement + screen-capture usage string
    └── Veil.entitlements
```

## Build & run

**Option A — XcodeGen (recommended):**

```bash
brew install xcodegen
cd Veil
xcodegen generate
open Veil.xcodeproj
```

**Option B — plain Xcode:** New → macOS App named `Veil` (SwiftUI, Swift),
delete the generated `ContentView.swift` / `VeilApp.swift`, drag in every
file from `Veil/`, add the `Info.plist` keys (`LSUIElement`,
`NSScreenCaptureUsageDescription`), set the deployment target to 14.0.

Then **Run (⌘R)**. On first screen read, macOS prompts for **Screen
Recording** — approve it in System Settings → Privacy & Security → Screen
Recording and relaunch.

## Configure

Open **Settings** (gear icon), pick OpenAI or Gemini, and paste an API
key (stored in your Keychain):
- OpenAI: <https://platform.openai.com/api-keys>
- Gemini: <https://aistudio.google.com/app/apikey>

## Roadmap / good first PRs

- Stream responses token-by-token.
- Drag-to-select region capture instead of the full display.
- A hotkey recorder UI (configurable shortcut).
- A local/offline model backend (e.g. an Ollama server).
- Conversation history persisted between launches.

## License

MIT — see [LICENSE](LICENSE).
