# ShadowTracker

A native macOS menu bar app for monitoring AI subscription quotas, even-pace burn rates, and reset countdowns across **Muse**, **Grok**, **Codex**, **Antigravity**, and **Claude** — with first-class **multi-account** tracking.

Built in pure Swift, SwiftUI, and AppKit to feel right at home in macOS.

## Highlights

- **Apple-Native macOS Design** — Translucent Control Center-style menu bar dropdown (`NSPopover`), adaptive light/dark template gauge icon, monospaced rounded numerals, SF Symbols, and standard grouped macOS Settings.
- **All 5 AI Providers**
  - **Codex** (OpenAI ChatGPT & Codex CLI `wham/usage` + local session fallback)
  - **Claude** (Anthropic Claude Code OAuth usage + Keychain & `.credentials.json`)
  - **Antigravity** (`agy` shared Gemini and Claude + GPT quota pools + multi-account Cockpit credentials)
  - **Grok** (xAI Grok CLI / SuperGrok weekly pool, monthly cap, and read-only banked resets)
  - **Muse** (Meta Muse Code `muse usage --json` 5-hour & weekly pools + Contributor Mode)
- **True Multi-Account Support** — Track any number of separate accounts per provider (for example, 2 work Codex accounts + 1 personal Codex account), each with its own label, quota bars, reset countdowns, 48-hour sparkline, and optional menu bar pin.
- **Frequent, Smart Updates** — Configurable background polling down to **every 30 seconds** (default 1 minute), instant stale-while-revalidate caching, automatic wake-from-sleep refresh, and instant refresh on dropdown open.
- **Even-Pace Bars & Red-Zone Alerts** — Every quota bar includes a subtle vertical pace tick showing expected even usage through the window, shifting smoothly from green to orange to red only when you are burning faster than pace.
- **Privacy-First & Local** — Reuses your existing local CLI sessions/Keychain credentials; manual tokens are stored exclusively in macOS Keychain.

## Building & Running

Requires **macOS 14.0+** and **Xcode / Swift 5.10+**.

```bash
# Run unit tests
swift test

# Build a native macOS app bundle (dist/ShadowTracker.app)
chmod +x Scripts/build-app.sh
./Scripts/build-app.sh

# Launch ShadowTracker in your menu bar
open dist/ShadowTracker.app
```

To install permanently, drag `dist/ShadowTracker.app` into `/Applications` and enable **Launch ShadowTracker at Login** in Settings.

## Tracking Multiple Accounts

ShadowTracker automatically discovers sibling profile folders in your home directory when you click **Scan Local Accounts**:

- **Codex**: `~/.codex`, `~/.codex-work`, `~/.codex-personal`, etc. (each containing `auth.json`)
- **Claude**: `~/.claude`, `~/.claude-work`, `~/.claude-personal`, plus macOS Keychain
- **Antigravity**: Every account inside `~/.antigravity_cockpit/credentials.json` is added separately, plus macOS Keychain (`gemini`/`antigravity`)
- **Grok**: `~/.grok`, `~/.grok-work`, `~/.grok-personal`, etc. (each containing `auth.json`)
- **Muse**: `~/.muse`, `~/.muse-work`, or custom `MUSE_HOME` CLI profiles

You can also click **`+`** in the dropdown menu at any time to add a new account and browse to any custom folder or store a manual token in Keychain.

## Inspiration

Inspired by the open-source AI usage monitoring community:
- [robinebers/openusage](https://github.com/robinebers/openusage)
- [steipete/CodexBar](https://github.com/steipete/CodexBar)
- [fdtorres1/AgentMeter](https://github.com/fdtorres1/AgentMeter)
- [Suppressor72/subscription-monitor](https://github.com/Suppressor72/subscription-monitor)
- [janekbaraniewski/openusage](https://github.com/janekbaraniewski/openusage)

## License

MIT License — see [LICENSE](LICENSE).
