# SteveCFDNS

**English** · [简体中文](README.zh-CN.md)

A native iOS / iPadOS / macOS Cloudflare management client built with SwiftUI — manage Zones, DNS records, SSL/TLS, Rulesets, analytics, Developer Platform resources (Workers, Pages, D1, KV, R2, Durable Objects, WAE, Turnstile, Zero Trust Access), widgets, local MCP, and AI ops right from your device.

> **Distribution Repository** — This repository hosts compiled packages and documentation. Source code updates are not published here.

## Download

Get the latest release from [GitHub Releases](https://github.com/zxfccmm4/SteveCFDNS/releases/latest), or download directly from this repository:

| Field | iOS / iPadOS | macOS |
| :--- | :--- | :--- |
| Version | `v1.1.0` (Build `7`) | `v1.1.0` (Build `7`) |
| Package | [`SteveCFDNS_v1.1.0_b7.ipa`](SteveCFDNS_v1.1.0_b7.ipa) (18.9 MB) | [`SteveCFDNS_v1.1.0_b7.dmg`](SteveCFDNS_v1.1.0_b7.dmg) (24.4 MB) |
| Architecture | `arm64` (iPhone & iPad) | Universal (`arm64` + `x86_64`) |
| Signing | Unsigned (Release) | Ad-hoc signed (Release) |
| SHA-256 | `3612f1da972f10310244838ce55cf48ccfccca3f66211c8fca5922b59a3ea081` | `c77422ed7ca1be52f6962a5f53083350093d36665bc15913c91104b3000064b4` |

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
| **AI Assistant** | Multi-conversation AI workspace powered by `AssistantKit` (Apple Intelligence + OpenAI, Anthropic Claude, Gemini, DeepSeek, OpenRouter, xAI Grok, Ollama, Magpie, custom endpoints) with 14 read tools, 11 inline-approval write tools, scope-aware cross-session memory, one-click context snapshot & error-log attachments, active trust-window badges, and interactive Wirefilter / SQL code-block actions. |
| **Cloudflare Skills** | 9 built-in operational playbooks (including Account Free-Tier Quota & Platform Audit), per-conversation pinned skills, Cloudflare-specific rewrite actions, and custom `SKILL.md` import. |
| **Widgets & Shortcuts** | 9 Home Screen widgets (including Account Free-Tier Quota Widget) plus Siri & Shortcuts App Intents with interactive Zone pickers, SSL mode switching, and traffic summaries. |
| **macOS Desktop & Local MCP** | Native macOS 26 Tahoe Liquid Glass console with collapsible platform sidebar groups, unified `⌘K` Command Palette (zones, 12 platform workspaces, AI actions), contextual AI & platform Inspectors, desktop `HSplitView` workbenches for D1 & KV, and an opt-in loopback-only (`127.0.0.1`) MCP JSON-RPC 2.0 server with 9 read-only tools. |

## What's New in v1.1.0 (Build 7)

- **Account-Level Cloudflare Developer Platform (iOS & macOS)**: Added a full **Cloud Platform** hub covering the **Free-Tier Quota Dashboard** (Workers 100k/day, D1 reads/writes, Durable Objects 20:1 WebSocket billing), full **Workers** detail management (Bindings, Cron Triggers, Custom Domains, Routes, Deployments, live Tail, Delete), **D1 Databases** with an interactive SQL console, **Workers KV** prefix search & value editor, **R2 Storage**, **Durable Objects**, **Cloudflare Pages** (retry & rollback), **WAE SQL Console**, **Turnstile**, and **Zero Trust Access**.
- **Smarter AI Assistant & Contextual Ops**: Expanded the AI Assistant to **14 read tools + 11 inline-approval write tools**, 3 new on-device `FoundationModels` tools, and a 9th built-in Skill (`account-quota-platform-audit`). Added active workspace context awareness, scope-prioritized cross-session memory, one-click **Zone Snapshot** and **Recent Error Logs** attachments in the composer `+` menu, live 1-hour trust-window badge with one-click revoke, Cloudflare-specific rewrite presets, and actionable Markdown code blocks (`wirefilter` → WAF rule creation, `sql`/`wae` → D1/WAE SQL console).
- **Refined macOS 26 Tahoe UI**: Reorganized the macOS sidebar into collapsible **Observability**, **Compute & Storage**, and **Security & Zero Trust** groups with live AI activity/approval dots and local MCP indicators; upgraded `⌘K` into a unified Command Palette across zones, platform modules, and AI actions; added contextual **AI** and **Platform** right-hand Inspectors, floating Liquid Glass platform headers (`⌘R` refresh, Dashboard deep links, 1-click AI audit), native `HSplitView` workbenches for D1 & KV, and polished Settings & Menu Bar Extra.
- **Analytics, Rulesets, Backup, Alerts, MCP & Quota Widget**: Upgraded 24h Analytics to hourly `httpRequests1hGroups` with HTTP status code / country breakdowns and DNS Query Analytics; fixed macOS SSL advanced settings & added Custom SSL / Origin CA certificates; upgraded Rulesets visual builder (`not (...)`, cookie/referer/ASN/threat-score, Snippets); added JSON Zone Config Backup & Diff, multi-channel Alert Center, Cross-Account Fleet & cost estimator, macOS loopback **Local MCP Server**, **Account Free-Tier Quota Widget**, and iOS 14-type DNS editor with multi-select batch actions.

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
