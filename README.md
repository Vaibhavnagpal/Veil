# Veil 👁️‍🗨️

A macOS menu-bar assistant that **reads your screen**, sends it to a vision
model (**Claude**, **OpenAI**, or **Gemini**), and answers questions about
what you're looking at — from a floating window that is **excluded from
screen recording and remote screen-sharing**.

> A small, dependency-free demo of ScreenCaptureKit, the
> `NSWindow.sharingType` privacy API, Carbon global hotkeys, Keychain
> storage, and multi-provider LLM integration. Fork it and build on it.

---

## What it does

- Press **⌘⇧Space** anywhere to toggle a translucent overlay.
- Type a question → Veil grabs a screenshot of the active display
  (excluding its own window) and asks your chosen model.
- The overlay floats over everything and follows you across Spaces.
- The overlay does **not** appear in screenshots, QuickTime recordings,
  or Zoom / Teams / Meet / Screen Sharing sessions.

## Features

- **Three AI backends** — Claude (Anthropic), OpenAI, and Gemini, switchable in Settings.
- **Capture-excluded overlay** via `NSWindow.sharingType = .none`.
- **One-shot screen capture** with ScreenCaptureKit that excludes the app's own window.
- **Global hotkey** (⌘⇧Space) using Carbon — no Accessibility permission required.
- **API keys stored in the macOS Keychain**, never on disk in plaintext.
- **No third-party dependencies.** Pure Swift + system frameworks.

## Why you'd want a window hidden from capture

The point isn't secrecy for its own sake — it's keeping *your* content out
of a frame you're sharing. Legitimate uses:

- A private notes / AI pane that stays invisible while you **screen-share on a call**.
- A **support or sales rep** keeping an internal cheat-sheet up during a customer screen-share.
- Debugging or demoing while recording, without your helper window in the capture.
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
*excludes this app's own windows* via `SCContentFilter`, so the model sees
what's behind the overlay, never the overlay itself.

## Requirements

- **macOS 14 (Sonoma) or newer** — `sharingType = .none` and `SCScreenshotManager` need it.
- **Xcode 15+** to build.
- An API key for at least one provider (see below).

## Build & run

```bash
brew install xcodegen      # one-time
cd Veil
xcodegen generate          # creates Veil.xcodeproj from project.yml
open Veil.xcodeproj
```

Then set your signing team and run:

1. Select the **Veil** target → **Signing & Capabilities**.
2. Check **Automatically manage signing** and pick your **Team**
   (a free personal Apple ID team works — but see the caution below).
3. Press **⌘R**.

## Configure

Open **Settings** (gear icon), pick a provider, and paste an API key
(stored in your Keychain):

| Provider | Key from | Notes |
|----------|----------|-------|
| Claude   | `console.anthropic.com` | Paid, usage-based. **Not** your Claude.ai subscription. |
| OpenAI   | `platform.openai.com/api-keys` | Paid, usage-based. |
| Gemini   | `aistudio.google.com/app/apikey` | **Has a free tier** — easiest no-cost option. |

Every question sends a screenshot, so images are the main cost driver on
the paid providers. Gemini's free tier is plenty for occasional personal use.

## ⚠️ Permissions & code signing (read this)

Veil reads the screen via ScreenCaptureKit, which requires the **Screen
Recording** permission (System Settings → Privacy & Security → Screen &
System Audio Recording). macOS prompts on first use.

**macOS only *remembers* that grant for apps signed with a stable developer
certificate.** If you build with a *free* personal Apple ID ("Sign to Run
Locally"), macOS treats each build as a new app and re-prompts for the
permission every time — and in some cases won't persist it at all. This is
an Apple policy for self-built apps, **not a bug in Veil**.

To make the permission stick permanently (including across rebuilds), build
and sign with a **paid Apple Developer account** ($99/yr). For casual
personal use, a free build still works — you just grant the permission each
session.

Veil **appears in the Screen Recording list by design.** That entry is
macOS honestly disclosing that the app can read your screen. There is no
supported way to read the screen while hiding from that list, and this
project does not attempt one.

## Limitations

- Blocks **software** capture only. A phone camera or an HDMI capture card
  pointed at the panel still sees it — those read the physical output.
- Relies on the other tool using Apple's capture APIs (Zoom, Teams, Meet,
  Screen Sharing all do).
- Debug builds are unoptimized; produce a Release build for distribution.

## Responsible use

This is a **personal tool for your own machine and your own work.** It is
**not** designed to defeat exam proctoring or lockdown browsers, to cheat
in interviews or certification tests, or to conceal screen access from the
owner of a machine — and it deliberately stays visible in the OS permission
list so it can't be used that way. Using a hidden AI aid in a proctored or
monitored setting typically violates that organization's rules. Please keep
it to contexts where everyone involved would be fine with it.

## Roadmap / good first PRs

- Stream responses token-by-token.
- Drag-to-select region capture instead of the full display.
- A configurable hotkey recorder.
- A local/offline model backend (e.g. an Ollama server).
- Conversation history persisted between launches.

## License

MIT — see [LICENSE](LICENSE).
