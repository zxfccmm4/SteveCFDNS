# App Store Metadata: SteveCFDNS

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

## In-App Purchases (Subscription + Lifetime)

### SteveCFDNS Pro
| | Product ID | Price | Duration |
|---|---|---|---|
| 月订阅 | `pro_monthly` | ¥18 ($2.99) | 1 Month |
| 年订阅 | `pro_yearly` | ¥98 ($12.99) | 1 Year |
| 终身买断 | `pro_lifetime` | ¥228 ($34.99) | Lifetime |

**Free Tier** — 基础功能免费使用：
- 单账号管理
- DNS 记录增删改查
- SSL/TLS 模式切换
- 缓存清理（全站）
- 页面规则管理
- Workers 只读列表

**Pro Tier** — 订阅解锁：
- 多账号支持（无限账号切换）
- 流量数据分析（图表、地理分布）
- 桌面小组件（Zone 状态、流量概览、核心指标）
- 快捷指令 (Siri Shortcuts)
- URL 精准缓存清理
- 防火墙与 WAF 规则管理
- Token 权限诊断
- 批量 DNS 导入/导出（CSV/BIND）
- 优先获得新功能

### Subscription Terms (App Store Review 必需)
- **zh-CN**: 订阅确认后，费用将从您的 Apple ID 账户扣除。订阅到期前 24 小时内将自动续费，届时费用将从账户扣除。您可以在「设置 > Apple ID > 订阅」中管理或取消订阅。取消操作将在当前订阅周期结束后生效。
- **en**: Payment will be charged to your Apple ID account at confirmation of purchase. Subscription automatically renews unless canceled at least 24 hours before the end of the current period. You can manage or cancel your subscription in Settings > Apple ID > Subscriptions. Cancellation takes effect at the end of the current billing period.

## Promotional Text
- **zh-CN**: 随时随地管理 Cloudflare。DNS、缓存、防火墙、流量分析，尽在掌控。Pro 订阅解锁完整体验。
- **en**: Manage Cloudflare on the go. DNS, cache, firewall, and analytics at your fingertips. Go Pro for the full experience.

## Keywords
- **zh-CN**: Cloudflare,DNS,域名,解析,防火墙,CDN,网络,运维,程序员,WAF,SSL,证书,小组件,快捷指令
- **en**: Cloudflare,DNS,domain,firewall,CDN,WAF,SSL,network,devops,admin,widgets,shortcuts,traffic,worker

## Description (zh-CN)
SteveCFDNS 是一款为开发者和站点管理员设计的 Cloudflare 原生管理工具。无需打开浏览器，在 iPhone 上即可快速调整 DNS 记录、清理缓存或监控站点流量。

本应用采用 SwiftUI 构建，不依赖任何第三方框架，确保轻快且安全的交互体验。所有 Token 均存储于系统 Keychain，请求直接发往官方 API，不经过任何中间服务器。

免费功能：
- 域名管理：查看 Zone 状态、名称服务器及订阅计划。
- DNS 记录：支持记录的增删改查。
- SSL/TLS：查看并切换加密模式，获取证书包详情。
- 缓存管理：一键清理全站缓存。
- 页面规则 (Page Rules)：创建、编辑、删除并调整规则优先级。
- Workers：只读列表，方便随时查看已部署的脚本。

Pro 订阅解锁（¥18/月 或 ¥98/年，¥228 终身买断）：
- 多账号支持：便捷切换多个账户，支持重命名及安全移除。
- 数据分析：直观的图表展示，涵盖请求数、带宽、威胁拦截及地理位置分布。
- 防火墙与 WAF：查看防火墙规则及阶段性 WAF 规则集。
- 批量 DNS 导入（CSV/BIND）及导出。
- URL 精准缓存清理。
- 权限诊断：针对 Token 权限不足提供修复方案。
- 桌面小组件：实时查看 Zone 状态、流量概览及核心指标。
- 快捷指令 (Siri Shortcuts)：通过语音或自动化清理缓存、检查状态。
- 优先获得新功能。

iOS 特性整合：
- 触感反馈：贯穿全局的细腻震动交互。
- 辅助功能：全面支持 VoiceOver。
- 离线查看：基于 SwiftData 的本地缓存技术。

订阅说明：订阅确认后，费用将从您的 Apple ID 账户扣除。订阅到期前 24 小时内将自动续费。您可以在「设置 > Apple ID > 订阅」中管理或取消订阅。

## Description (en)
SteveCFDNS is a native iOS client built for developers and site admins who use Cloudflare. Skip the mobile browser and manage your DNS, security, and traffic directly from your iPhone.

Built with SwiftUI and zero third-party dependencies, SteveCFDNS focuses on speed and privacy. Your API tokens stay in your system Keychain, and all requests go directly to Cloudflare — no developer servers involved.

Free Features:
- Zone Management: View status, name servers, and plan details at a glance.
- DNS Records: Create, edit, and delete records.
- SSL/TLS: Toggle encryption modes and view certificate package info.
- Cache Purge: Clear your entire site cache.
- Page Rules: Full management of rules, including creation, editing, and reordering.
- Workers: Read-only script list for quick reference.

Pro Subscription ($2.99/mo, $12.99/yr, or $34.99 lifetime):
- Multi-Account: Add, switch, or rename multiple accounts with ease.
- Traffic Analytics: Detailed charts for requests, bandwidth, threats, and traffic by country.
- Firewall & WAF: Browse firewall rules and phase-based WAF rulesets.
- Bulk DNS Import/Export (CSV/BIND).
- Purge specific files by URL.
- Token Diagnostics: Actionable suggestions to fix permission issues.
- Home Screen Widgets: Zone status, traffic trends, and key metrics.
- Siri Shortcuts: Trigger cache purges or status checks via voice or automation.
- Early access to new features.

Deep iOS Integration:
- Haptic Feedback: Tactile interactions throughout the app.
- Accessibility: Full VoiceOver support.
- Offline Access: SwiftData-powered local caching for viewing data without a connection.

Subscription Terms: Payment will be charged to your Apple ID account at confirmation of purchase. Subscription automatically renews unless canceled at least 24 hours before the end of the current period. Manage or cancel in Settings > Apple ID > Subscriptions.

## What's New (v1.0)
- **zh-CN**: 初始版本发布。支持 DNS 管理、缓存清理、流量分析及小组件。
- **en**: Initial release. Support for DNS management, cache purging, analytics, and widgets.
