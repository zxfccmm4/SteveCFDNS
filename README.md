# SteveCFDNS

**English** · [简体中文](README.zh-CN.md)

A native iOS / iPadOS / macOS Cloudflare management client built with SwiftUI — manage Zones, DNS records, SSL/TLS, Rulesets, analytics, Developer Platform resources (Workers, Pages, D1, KV, R2, Durable Objects, WAE, Turnstile, Zero Trust Access), widgets, local MCP, and AI ops right from your device.

> **Distribution Repository** — This repository hosts compiled packages and documentation. Source code updates are not published here.

## Download

Get the latest release from [GitHub Releases](https://github.com/zxfccmm4/SteveCFDNS/releases/latest), or download directly from this repository:

| Field | iOS / iPadOS | macOS |
| :--- | :--- | :--- |
| Version | `v1.2.0` (Build `9`) | `v1.2.0` (Build `9`) |
| Package | [`SteveCFDNS_v1.2.0_b9.ipa`](SteveCFDNS_v1.2.0_b9.ipa) (19.8 MB) | [`SteveCFDNS_v1.2.0_b9.dmg`](SteveCFDNS_v1.2.0_b9.dmg) (26.4 MB) |
| Architecture | `arm64` (iPhone & iPad) | Universal (`arm64` + `x86_64`) |
| Signing | Unsigned (Release) | Ad-hoc signed (Release) |
| SHA-256 | `b09413c2a1d05d3c3cdd8e7c41cf237928ae32e9fa60094335668fd5dc56ecf5` | `89c761da62d03631be4ad24cb80ef75fb0c3b498472716b908613e243323777a` |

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
| **AI Assistant** | Multi-conversation AI workspace powered by `AssistantKit v0.3.0` (Apple Intelligence & Private Cloud Compute with unified `FoundationModels` tool bridge + OpenAI Chat/Responses API, Anthropic Claude with Prompt Caching, Gemini, DeepSeek, OpenRouter, xAI Grok, Ollama, Magpie, custom endpoints) featuring native macOS `NSTextView` & iOS `UITextView` composers, iOS half-sheet contextual Copilot on Zone & Platform views, 14 read tools with Cloudflare Dashboard deep-link citations, 11 inline-approval write tools, per-conversation MCP tool-group governance, 4 Cloudflare chat templates, multimodal image/PDF/audio input, native `MarkdownTextView` long-image export, reply version history, real token & cache-hit telemetry, and shared Wirefilter / SQL code-block actions across iOS & macOS. |
| **Cloudflare Skills** | 9 built-in operational playbooks (including Account Free-Tier Quota & Platform Audit), per-conversation pinned skills, Cloudflare-specific rewrite actions, and custom `SKILL.md` import. |
| **Widgets & Shortcuts** | 9 Home Screen widgets (including Account Free-Tier Quota Widget) plus Siri & Shortcuts App Intents with interactive Zone pickers, SSL mode switching, and traffic summaries. |
| **macOS Desktop & Local MCP** | Native macOS 26 Tahoe Liquid Glass console with collapsible platform sidebar groups, unified `⌘K` Command Palette (zones, 12 platform workspaces, AI actions), contextual AI & platform Inspectors, desktop `HSplitView` workbenches for D1 & KV, and an opt-in loopback-only (`127.0.0.1`) MCP JSON-RPC 2.0 server with 9 read-only tools. |

## What's New in v1.2.0 (Build 9)

- **Upgraded to `AssistantKit v0.3.0` (`MarkdownView 4.9.1` & `Litext 3.8.1`)**:
  - **Unified Apple `FoundationModels` Tool Bridge**: Replaced the legacy 8 read-only on-device tools with `AssistantFoundationModelsToolProxy`, bringing all 25 Cloudflare read/write tools, Skills, and MCP tools to Apple Intelligence & Private Cloud Compute with full domain-scope filtering, inline write approvals, and Trace cards.
  - **iOS Half-Sheet Contextual Copilot & Cross-Platform Code Actions**: Added one-tap AI diagnosis (`AssistantIOSCopilotSheet`) to iOS Zone Detail and Developer Platform Hub with auto-scoped live context snapshots and quick prompts, and unified interactive Wirefilter / SQL / follow-up Markdown code-block actions across iOS and macOS.
  - **Cloudflare Dashboard Citations, MCP Governance & macOS Inspector Telemetry**: Attached canonical Cloudflare Dashboard URLs to all read tools for automatic `[^1]` citation resolution (`AssistantCitationResolver`), added per-conversation `.mcpDefault` tool-group toggles and cross-platform `AssistantMCPServerEditorSheet` (Streamable HTTP + Legacy SSE + Keychain headers), and surfaced real turn token usage, Prompt Cache hit rate, external MCP status, native S/M/L long-image export, and chat template management inside the macOS AI Inspector & iOS Settings.
  - **Next-Gen Protocols, UIKit Composer & Multimodal Upgrades**: Added OpenAI Responses API (`/responses`), Anthropic Prompt Caching breakpoints & prefix stabilization, native iOS `UITextView` multiline composer with Liquid Glass toolbar overflow fixes, multimodal audio input, live streaming generated images, reply version history (`PreviousVersionsSheetView`), redacted JSON config import/export, model capability overrides, and configurable haptic strength.
- **Precision Edge Console UI & Diagnostics Redesign**:
  - **Unified Semantic Visual System**: Adopted the `Edge Cobalt` + `Edge Amber` instrument palette across iOS, macOS, and all 9 Home Screen Widgets, introducing 2-tier SF Mono `DNSRecordTypeBadge` pills, a hop-by-hop `SSLEncryptionChainCard` (`Visitor → Cloudflare Edge → Origin`), and an iOS Settings console health telemetry strip (Accounts, Token Permissions, Error Logs).
  - **Rebuilt Diagnostics & Logs Experience**: Overhauled iOS `LogsView` and macOS `MacDiagnosticsWindowView` with category filtering, real-time error/warning telemetry, latest-error quick copy, and improved AI Log Insight presentation, plus full 5-language localization parity for all new UI strings.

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
