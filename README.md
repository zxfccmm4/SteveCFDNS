# SteveCFDNS

**English** · [简体中文](README.zh-CN.md)

A native iOS / iPadOS / macOS Cloudflare management client built with SwiftUI — manage DNS records, SSL/TLS, rules, cache, analytics, widgets, and AI ops right from your device.

> **Distribution Repository** — This repository hosts only the compiled packages and documentation. Source code is not published here.

## Download

Get the latest release from [GitHub Releases](https://github.com/zxfccmm4/SteveCFDNS/releases/latest), or download directly from this repository:

| Field | iOS / iPadOS | macOS |
| :--- | :--- | :--- |
| Version | `v1.0.3` (Build `4`) | `v1.0.3` (Build `4`) |
| Package | [`SteveCFDNS_v1.0.3_b4.ipa`](SteveCFDNS_v1.0.3_b4.ipa) (19.9 MB) | [`SteveCFDNS_v1.0.3_b4.dmg`](SteveCFDNS_v1.0.3_b4.dmg) (27.3 MB) |
| Architecture | `arm64` (iPhone & iPad) | Universal (`arm64` + `x86_64`) |
| Signing | Unsigned (Release) | Ad-hoc signed (Release) |
| SHA-256 | `4b56ede82b5c2cf77aa61fdca209761dac007ac4a50d65886ddb746c2d12f605` | `0773459c916a82b2e6d320930c1cb540a566131630baf7029dd9759c685f4855` |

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
| **Zones** | View zone status, name servers, plan details, toggle Development Mode, purge full or per-URL cache, inspect domain registration/expiration dates, and add renewal reminders to Calendar. |
| **DNS Records** | Create, edit, delete, search, filter, import, and export DNS records (`A`, `AAAA`, `CNAME`, `MX`, `TXT`, `NS`, etc.) with Cloudflare Proxy toggles. |
| **SSL/TLS** | Switch encryption modes and inspect edge certificate packs. |
| **Rules Center** | Manage Page Rules, WAF / Firewall custom rules, and phase-based Rulesets. |
| **Analytics** | Requests, page views, unique visitors, bandwidth trends, plus cache hit rate, cached bandwidth ratio, and threat counters. |
| **Workers** | Read-only list of deployed Cloudflare Workers scripts. |
| **AI Assistant** | Multi-conversation AI workspace supporting Apple Intelligence (on-device & Private Cloud Compute) and remote providers (OpenAI, Anthropic Claude, Google Gemini, DeepSeek, OpenRouter, xAI Grok, Ollama, Magpie, custom OpenAI/Anthropic-compatible endpoints). Features full-text history search, thinking disclosure, collapsible tool execution cards, domain scope filtering, and per-conversation inline confirmation for write operations. |
| **Cloudflare Skills** | 8 built-in operational playbooks — DNS migration audit, SSL/TLS hardening, cache tuning, WAF threat triage, Workers inspection, full-account health check, email deliverability (SPF/DKIM/DMARC), and Page Rules migration — plus per-conversation pinned skills and custom `SKILL.md` import. |
| **Widgets** | 8 Home Screen widgets: Zone Status, Traffic Overview, Traffic Metrics, Traffic Trend, Zone Health, Zone Monitor, Multi-Zone Compare, and Zone Highlight. |
| **Siri & Shortcuts** | App Intents for purging zone cache, listing zones, creating DNS records, and toggling Development Mode. |
| **Multi-Account & Diagnostics** | Manage multiple Cloudflare API Tokens in system Keychain, probe token permissions with fix suggestions, and view cached data offline via SwiftData. |
| **macOS Experience** | Collapsible conversation history sidebar, native Markdown export, hover message actions, quick model switcher in the toolbar, searchable model picker with vendor filters and recommended badges. |

## What's New in v1.0.3 (Build 4)

- **AssistantKit-Powered AI Workspace**: Replaced the built-in AI assistant engine and UI across macOS and iOS/iPadOS with [`AssistantKit`](https://github.com/zxfccmm4/AssistantKit) (`AssistantKit` + `AssistantUI`), bringing smoother streaming output, rolling context compaction, Ask / Agent mode switching, Trace inspection sheets, rich attachments, and GPU disintegration effects.
- **Full Cloudflare Tooling & Risk-Rated Inline Approval**: Migrated all 14 Cloudflare operational tools (8 read-only + 6 write tools) to the `AssistantTool` protocol with structured risk badges (`.modify` / `.destructive`), inline composer approval cards, and optional 1-hour per-conversation trust.
- **Preserved Skills, Domain Scope & On-Device Intelligence**: Retained all 8 built-in Cloudflare Skills (`SKILL.md` import & progressive loading), per-conversation Cloudflare domain/account scope filtering, Apple Intelligence on-device / Private Cloud Compute support, and the standalone AI Log Insights feature.
- **Unified Settings & Floating Accessory**: Updated iOS Settings and macOS AI Settings tabs to use `AssistantUI` provider & skills managers, and mounted `.assistantBottomAccessory` on iOS 26.1+ alongside the domain scope selector.

## Languages

English · 简体中文 · 繁體中文 · 日本語 · 한국어

## Privacy & Security

- Cloudflare API Tokens are stored locally in the system Keychain.
- Cloudflare management requests connect directly to `api.cloudflare.com`.
- Domain expiration lookups query RDAP / WHOIS only for domains you explicitly view.
- When a remote AI provider is selected, chat content and tool results are sent to that provider; all write operations still require manual confirmation.

## Contact

- X / Twitter: [@st7evechou](https://twitter.com/st7evechou)
- Telegram: [t.me/st7evee](https://t.me/st7evee)
