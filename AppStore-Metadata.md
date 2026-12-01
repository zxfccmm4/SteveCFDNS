# App Store Metadata: SteveCFDNS

- macOS 发布文案与截图规划见 `docs/macOS-app-store-metadata.md`

## Basic Information
- **App Name (zh-CN)**: SteveCFDNS
- **App Name (en)**: SteveCFDNS
- **Subtitle (zh-CN)**: Cloudflare 域名与安全管理
- **Subtitle (en)**: Manage Cloudflare on the go
- **Category**: Utilities (Primary), Developer Tools (Secondary)
- **Age Rating**: 4+
- **Copyright**: © 2025 Steve Zhou
- **Privacy URL**: https://stevecfdns.surgeee.me/privacy
- **Support URL**: https://stevecfdns.surgeee.me
- **Terms of Use URL**: https://stevecfdns.surgeee.me/terms

## Pricing
SteveCFDNS is free to download and includes all features. There are no in-app purchases or subscriptions.

## Promotional Text
- **zh-CN**: 随时随地管理 Cloudflare。DNS、缓存、规则、流量分析，尽在掌控。
- **en**: Manage Cloudflare on the go. DNS, cache, rules, and analytics at your fingertips.

## Keywords
- **zh-CN**: Cloudflare,DNS,域名,解析,防火墙,CDN,网络,运维,程序员,WAF,SSL,证书,小组件,快捷指令
- **en**: Cloudflare,DNS,domain,firewall,CDN,WAF,SSL,network,devops,admin,widgets,shortcuts,traffic,worker

## Description (zh-CN)
SteveCFDNS 是一款为开发者和站点管理员设计的 Cloudflare 原生管理工具。无需打开浏览器，在 iPhone 上即可快速调整 DNS 记录、清理缓存或监控站点流量。

本应用采用 SwiftUI 构建，不依赖任何第三方框架。所有 Token 均存储于系统 Keychain；Cloudflare 数据请求直接发往官方 API。为显示域名注册与到期信息，应用会将你主动查看的域名发送到域名查询服务进行 WHOIS 查询，详见隐私政策。

功能：
- 域名管理：查看 Zone 状态、名称服务器及订阅计划。
- DNS 记录：支持记录的增删改查、搜索、筛选及导入导出。
- SSL/TLS：查看并切换加密模式，获取证书包详情。
- 缓存管理：一键清理全站缓存，或按 URL 精准清理。
- 规则中心：管理 Page Rules、防火墙及各类 Ruleset phase。
- 流量分析：请求数、浏览、日访客峰值与带宽趋势。
- Workers：只读列表，方便随时查看已部署的脚本。
- Token 权限诊断：检测缺失权限并生成修复建议。
- 多账户：保存并切换多个 Cloudflare API Token。
- 桌面小组件：Zone 状态、流量概览及核心指标（数据由主 App 刷新后同步）。
- 快捷指令：通过语音或自动化清理缓存、检查状态。

iOS 特性整合：
- 触感反馈：贯穿全局的细腻震动交互。
- 辅助功能：主要操作提供 VoiceOver 标签与可点击区域。
- 离线查看：基于 SwiftData 的本地缓存；无法联网时会明确提示当前为缓存数据。

## Description (en)
SteveCFDNS is a native iOS client built for developers and site admins who use Cloudflare. Skip the mobile browser and manage your DNS, security, and traffic directly from your iPhone.

Built with SwiftUI and zero third-party dependencies. Your API tokens stay in your system Keychain, and Cloudflare data requests go directly to Cloudflare. To display domain registration and expiration dates, the app sends the domain you explicitly open to a domain lookup service for a WHOIS query; see the privacy policy for details.

Features:
- Zone Management: View status, name servers, and plan details at a glance.
- DNS Records: Create, edit, delete, search, filter, import, and export records.
- SSL/TLS: Toggle encryption modes and view certificate package info.
- Cache Purge: Clear your entire site cache or purge specific URLs.
- Rules Center: Manage Page Rules, firewall rules, and phase-based rulesets.
- Traffic Analytics: Requests, page views, peak daily visitors, and bandwidth trends.
- Workers: Read-only script list for quick reference.
- Token Diagnostics: Detect missing permissions and generate fix suggestions.
- Multi-Account: Save and switch between multiple Cloudflare API tokens.
- Home Screen Widgets: Zone status, traffic trends, and key metrics (updated after the main app refreshes its snapshot).
- Siri Shortcuts: Trigger cache purges or status checks via voice or automation.

Deep iOS Integration:
- Haptic Feedback: Tactile interactions throughout the app.
- Accessibility: VoiceOver labels and tappable targets on primary actions.
- Offline Access: SwiftData-powered local caching with an explicit stale-data notice when the network is unavailable.

## What's New (v1.0)
- **zh-CN**: 初始版本发布。支持 DNS 管理、缓存清理、流量分析及小组件。
- **en**: Initial release. Support for DNS management, cache purging, analytics, and widgets.
