# SteveCFDNS macOS App Store Metadata

## Basic Information

- App Name (zh-CN): `SteveCFDNS`
- App Name (en): `SteveCFDNS`
- Subtitle (zh-CN): `Cloudflare 桌面管理台`
- Subtitle (en): `Native Cloudflare control for Mac`
- Primary Category: `Utilities`
- Secondary Category: `Developer Tools`
- Bundle Identifier: `com.surgeee.stevecfdns.mac`

## Promotional Text

- zh-CN: `在 Mac 上集中处理 Cloudflare 的 DNS、缓存、规则与流量分析。无需浏览器标签页，常用操作一步完成。`
- en: `Manage Cloudflare from your Mac with native tools for DNS, cache, rules, and traffic analytics. Skip the browser tab sprawl.`

## Pricing

SteveCFDNS for macOS is free and includes all features. There are no in-app purchases or subscriptions.

## Feature Positioning

- Multi-zone overview and zone detail browsing
- Multi-account switching
- DNS record management
- Cache purge, including URL-specific purge
- SSL/TLS and common zone settings review
- Page Rules and Rulesets editing
- Traffic analytics and charts
- Token diagnostics
- Bulk DNS import/export
- Shortcuts / App Intents support on macOS

### Deferred From macOS MVP

- Native macOS widgets are not in the first release

## Description (zh-CN)

SteveCFDNS 是一款面向开发者与站点管理员的原生 macOS Cloudflare 管理工具。你可以直接在 Mac 上查看 Zone 状态、维护 DNS 记录、清理缓存、编辑规则，并处理常见的安全与性能配置，而不必在浏览器和控制台页面之间反复切换。

应用使用 SwiftUI 构建。Cloudflare 数据请求直接发送到 Cloudflare API；为显示域名注册与到期信息，应用会将你主动查看的域名发送到域名查询服务进行 WHOIS 查询。账号 Token 保存在系统 Keychain，中间缓存使用本地存储与共享容器，以便在桌面端保持稳定、快速的操作体验。

功能包括：

- 查看 Zone 状态、名称服务器与方案信息
- 多账户管理与快速切换
- 增删改查 DNS 记录，支持导入导出
- 清理整站缓存或按 URL 精准清理
- 查看并调整 SSL/TLS 与常见配置项
- 管理 Page Rules 与 Rulesets
- 流量与请求分析
- Token 权限诊断
- macOS 快捷指令支持

## Description (en)

SteveCFDNS is a native macOS client for developers and site admins who manage Cloudflare every day. Review zones, edit DNS records, purge cache, adjust rules, and inspect traffic without bouncing between browser tabs.

The app is built with SwiftUI. Cloudflare data requests go directly to Cloudflare APIs; to display domain registration and expiration dates, the app sends the domain you explicitly open to a domain lookup service for a WHOIS query. Your account token stays in the system Keychain, while local caches and shared container data keep the desktop workflow fast and predictable.

Features include:

- Zone status and plan overview
- Multi-account switching
- DNS record create, edit, delete, import, and export
- Full-zone and URL-specific cache purge
- SSL/TLS and common configuration review
- Page Rules and Rulesets management
- Traffic analytics
- Token diagnostics
- macOS Shortcuts support

## Screenshot Captions

1. `在双栏界面中快速切换账户与 Zone`
   `Switch accounts and zones from a native split view`
2. `在桌面端批量处理 DNS 记录`
   `Manage DNS records with a desktop-first workflow`
3. `直接编辑 Cloudflare 规则表达式`
   `Edit Cloudflare rule expressions natively on Mac`
4. `查看请求与流量趋势`
   `Inspect requests, bandwidth, and traffic trends`
5. `诊断 Token 权限并快速修复`
   `Diagnose token permission gaps before they block work`

## What’s New (macOS 1.0)

- zh-CN: `首个 macOS 版本上线，支持 Zone 管理、DNS、缓存清理、规则编辑、流量分析与多账户。`
- en: `First macOS release with zone management, DNS tools, cache purge, rules editing, traffic analytics, and multi-account support.`
