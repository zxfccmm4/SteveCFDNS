# SteveCFDNS

**English** · [简体中文](README.zh-CN.md)

A native iOS / iPadOS / macOS Cloudflare management client built with SwiftUI — manage Zones, DNS records, SSL/TLS, Rulesets, analytics, Developer Platform resources (Workers, Pages, D1, KV, R2, Durable Objects, WAE, Turnstile, Zero Trust Access), widgets, local MCP, and AI ops right from your device.

> **Distribution Repository** — This repository hosts compiled packages and documentation. Source code updates are not published here.

## Download

Get the latest release from [GitHub Releases](https://github.com/zxfccmm4/SteveCFDNS/releases/latest), or download directly from this repository:

| Field | iOS / iPadOS | macOS |
| :--- | :--- | :--- |
| Version | `v1.2.1` | `v1.2.1` |
| Package | [`SteveCFDNS_v1.2.1.ipa`](SteveCFDNS_v1.2.1.ipa) (14.0 MB) | [`SteveCFDNS_v1.2.1.dmg`](SteveCFDNS_v1.2.1.dmg) (24.2 MB) |
| Architecture | `arm64` (iPhone & iPad) | Universal (`arm64` + `x86_64`) |
| Signing | Unsigned (Release) | Ad-hoc signed (Release) |
| SHA-256 | `4981bc5a5e49ffa2516dab35ee433e737a9422a58b4eb8de5a954f8304a7ccdb` | `a67b71d63c6d4f341b08412c06008ea6bb5bdcdba0e04a6bace5811c35c70d38` |

## Installation

### iOS / iPadOS

The IPA is **unsigned**. Choose any of the following sideloading methods:

- **TrollStore** — Install directly without re-signing.
- **AltStore / SideStore / Sideloadly** — Re-sign with your Apple ID and install.
- **Custom Signing Certificate** — Re-sign with your own developer or distribution certificate.

> Note: When re-signing with a free Apple ID, iOS limits active extensions and App Group entitlements; Home Screen Widgets require the main app and widget extension to share an App Group.

### macOS

The DMG is **ad-hoc signed** but not notarized. After installing to `/Applications`, allow it once:

1. Right-click `SteveCFDNSMac.app` → **Open**, then confirm.
2. If macOS still blocks it, run `xattr -cr /Applications/SteveCFDNSMac.app` in Terminal, or allow it under **System Settings → Privacy & Security**.

## Requirements

- **iOS / iPadOS 17.0+** (`arm64`), or **macOS 26.0+** (Apple silicon & Intel)
- **iOS / iPadOS 26.0+** on an Apple Intelligence-capable device for the on-device AI Assistant and AI Log Insights; on macOS, any configured remote AI provider works
- A [Cloudflare API Token](https://dash.cloudflare.com/profile/api-tokens)

## Features

| Module | Highlights |
| :--- | :--- |
| **Zones & Backup** | View zone status, name servers (including original registrar NS), plan details, toggle Development Mode & Cloudflare Proxy pause, selective cache purge (URL / prefix / host / tag), domain registration/expiration & Calendar reminders, plus full JSON Zone configuration snapshot backup, diff, and additive DNS restore. |
| **DNS Records** | Create, edit, delete, search, filter, batch proxy/delete, BIND import/export across 14 record types (`A`, `AAAA`, `CNAME`, `MX`, `TXT`, `NS`, `SRV`, `CAA`, `HTTPS`, `SVCB`, `PTR`, `TLSA`, `SPF`, `URI`). |
| **SSL/TLS** | Switch encryption modes, manage advanced edge settings (`Always Use HTTPS`, `Automatic HTTPS Rewrites`, `TLS 1.3`, `Min TLS Version`), and inspect Edge Certificate Packs, Custom SSL certificates, and Origin CA certificates. |
| **Rules Center** | Manage Page Rules and all 11 Rulesets phases with a visual Wirefilter builder supporting negated clauses (`not (...)`), cookie/referer/ASN/threat-score fields, numeric operators, and structured Snippets configuration. |
| **Analytics** | Hourly (24h `httpRequests1hGroups`) and multi-day traffic trends, cache hit rate, cached bandwidth ratio, threat blocking, HTTP status code & top country breakdowns, plus DNS Query Analytics. |
| **Developer Platform** | Account-level Free-Tier Quota Dashboard (Workers / D1 / Durable Objects with 20:1 WebSocket billing math), Workers full management (Bindings, Cron triggers, Custom Domains, Routes, Deployments, live Tail, Delete), Cloudflare Pages (deployments, retry & rollback), D1 SQL Console, Workers KV browser/editor, R2 Buckets, Durable Objects, WAE SQL Console, Turnstile widgets, and Zero Trust Access. |
| **Alerts & Multi-Account Fleet** | Cross-account zone fleet overview with upcoming expiry counters and multi-currency Cloudflare plan cost estimation, plus rule-based alerting to Apple notifications, Webhook, Telegram, Bark, Feishu, WeCom, and DingTalk. |
| **AI Assistant** | Multi-conversation AI workspace powered by `AssistantKit v0.3.3` (Apple Intelligence & Private Cloud Compute with unified `FoundationModels` tool bridge + OpenAI Chat/Responses API, Anthropic Claude with Prompt Caching, Gemini, DeepSeek, OpenRouter, xAI Grok, Ollama, Magpie, custom endpoints) featuring native macOS `NSTextView` & iOS `UITextView` composers, iOS half-sheet contextual Copilot on Zone & Platform views, 14 read tools with Cloudflare Dashboard deep-link citations, 11 inline-approval write tools, per-conversation MCP tool-group governance, 4 Cloudflare chat templates, multimodal image/PDF/audio input, native `MarkdownTextView` long-image export, reply version history, real token & cache-hit telemetry, and shared Wirefilter / SQL code-block actions across iOS & macOS. |
| **Cloudflare Skills** | 9 built-in operational playbooks (including Account Free-Tier Quota & Platform Audit), per-conversation pinned skills, Cloudflare-specific rewrite actions, and custom `SKILL.md` import. |
| **Widgets & Shortcuts** | 9 Home Screen widgets (including Account Free-Tier Quota Widget) plus Siri & Shortcuts App Intents with interactive Zone pickers, SSL mode switching, and traffic summaries. |
| **macOS Desktop & Local MCP** | Native macOS 26 Tahoe Liquid Glass console with collapsible platform sidebar groups, unified `⌘K` Command Palette (zones, 12 platform workspaces, AI actions), contextual AI & platform Inspectors, desktop `HSplitView` workbenches for D1 & KV, and an opt-in loopback-only (`127.0.0.1`) MCP JSON-RPC 2.0 server with 9 read-only tools. |

## What's New in v1.2.1

- **Core Networking, Concurrency & Storage Performance**:
  - Switched `CloudflareAPIClient` to a shared HTTP/2 `URLSession`, off-MainActor JSON decoding, race-free concurrent GET coalescing, and strict path-segment escaping, plus account-isolated SwiftData/disk caching.
  - Migrated WidgetKit snapshot storage to per-file atomic JSON files in the App Group shared container with `WidgetSnapshotBundle` single-load `O(1)` lookups and automatic one-time migration from `UserDefaults`.
  - Enabled Cloudflare batch DNS mutations (`batchDNSRecords`), Ruleset entrypoint caching, bounded-concurrency alert/widget refreshes, and Keychain-backed storage for alert channel secrets and the macOS local MCP Bearer token (with incremental 1 MiB TCP framing).
- **AI Assistant & Diagnostics (`AssistantKit v0.3.3`)**:
  - Enforced per-conversation `scopedZoneIDs` checks across write tools, cleared stale zone context on account switches, added short-TTL zone/account lookup caches, added atomic DNS record type replacement via `batchDNSRecords`, and merged `list_firewall_rules` into `list_phase_rules`.
  - Fixed Apple Intelligence `LogInsightService` cross-call context accumulation by isolating per-summary sessions and tightening character budgets, and updated Shortcuts App Intents to reuse per-account tokens safely.
- **UI Responsiveness & Platform Polish**:
  - Isolated macOS toast feedback, hover states, and lazy `CloudflareAssistantPresence` initialization so cold launch and tab/inspector switching stay responsive; restored 3-state TLS 1.3 (`on`/`zrt`/`off`) and `#` execution ordering in macOS Rules.
  - Shared `PlatformClipboard` (with transient/60s-expiring copy for sensitive tokens/secrets), `DomainCalendarReminderService`, and `WorkerDetailViewModel` across iOS and macOS, while reducing the package footprint.

## Languages

English · 简体中文 · 繁體中文 · 日本語 · 한국어

## Privacy & Security

- Cloudflare API Tokens and AI API keys are stored locally in the system Keychain.
- Cloudflare management requests connect directly to `api.cloudflare.com`; the optional macOS MCP Server binds strictly to `127.0.0.1` with Bearer authentication and read-only tools.
- Domain expiration lookups query RDAP / WHOIS (or your custom endpoint) only for domains you explicitly view.
- When a remote AI provider is selected, chat content and tool results are sent to that provider; all write operations still require explicit inline approval.

## Contact

- X / Twitter: [@st7evechou](https://twitter.com/st7evechou)
- Telegram: [t.me/st7evee](https://t.me/st7evee)
