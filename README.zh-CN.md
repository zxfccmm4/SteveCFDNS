# SteveCFDNS

[English](README.md) · **简体中文**

为开发者与站点管理员打造的原生 iOS / iPadOS / macOS Cloudflare 管理客户端（SwiftUI），随时随地管理域名、DNS 记录、SSL/TLS、Rulesets、流量分析、Cloudflare 开发者平台（Workers / Pages / D1 / KV / R2 / Durable Objects / WAE / Turnstile / Zero Trust Access）、桌面小组件、本地 MCP 服务与 AI 运维助手。

> **分发仓库说明** — 本仓库仅用于发布编译后的安装包与说明文档，不包含最新源码更新。

## 下载

前往 [GitHub Releases](https://github.com/zxfccmm4/SteveCFDNS/releases/latest) 下载，或直接获取仓库根目录下的安装包：

| 项目 | iOS / iPadOS | macOS |
| :--- | :--- | :--- |
| 版本 | `v1.1.0`（Build `7`） | `v1.1.0`（Build `7`） |
| 安装包 | [`SteveCFDNS_v1.1.0_b7.ipa`](SteveCFDNS_v1.1.0_b7.ipa)（18.9 MB） | [`SteveCFDNS_v1.1.0_b7.dmg`](SteveCFDNS_v1.1.0_b7.dmg)（24.4 MB） |
| 架构 | `arm64`（支持 iPhone 与 iPad） | 通用二进制（`arm64` + `x86_64`） |
| 签名状态 | 未签名（Release 构建） | Ad-hoc 临时签名（Release 构建） |
| SHA-256 | `3612f1da972f10310244838ce55cf48ccfccca3f66211c8fca5922b59a3ea081` | `c77422ed7ca1be52f6962a5f53083350093d36665bc15913c91104b3000064b4` |

## 安装方式

### iOS / iPadOS

本 IPA 为**未签名**版本，任选其一安装：

- **TrollStore** — 直接导入安装，无需重签。
- **AltStore / SideStore / Sideloadly** — 使用个人 Apple ID 重签后侧载安装。
- **自有证书** — 使用个人开发者或分发证书重签安装。

> 说明：使用免费 Apple ID 重签时，受限于扩展数量与 App Group 权限，桌面小组件功能可能无法完整保留；完整体验建议使用 TrollStore 或完整开发者证书签名。

### macOS

DMG 内的 App 为 **Ad-hoc 临时签名**，未经过公证。安装到「应用程序」后首次打开：

1. 在访达中右键 `SteveCFDNSMac.app` → **打开**，再次确认即可。
2. 若仍被系统拦截，可在终端执行 `xattr -cr /Applications/SteveCFDNSMac.app`，或在「系统设置 → 隐私与安全性」中允许打开。

## 系统要求

- **iOS / iPadOS 17.0+**（`arm64`）；或 **macOS 26.0+**（支持 Apple 芯片与 Intel）
- **iOS / iPadOS 26.0+** 及支持 Apple Intelligence 的设备可使用端侧 AI 助手与日志智能分析；macOS 端可直接使用任意已配置的远程 AI 服务商
- 一个可用的 [Cloudflare API Token](https://dash.cloudflare.com/profile/api-tokens)

## 核心功能

| 模块 | 说明 |
| :--- | :--- |
| **域名管理与配置备份** | 查看 Zone 状态、权威/原注册商 NS 与套餐，切换开发模式与代理暂停，按 URL / 前缀 / 主机名 / Cache-Tag 精准清理缓存，查询注册/到期日期并添加日历提醒；支持全量 JSON 配置快照导出、差异对比与增量 DNS 恢复。 |
| **DNS 记录** | 完整的增删改查、搜索、筛选、双端批量代理/删除及 BIND 导入导出，双端支持全部 14 种记录类型（`A`、`AAAA`、`CNAME`、`MX`、`TXT`、`NS`、`SRV`、`CAA`、`HTTPS`、`SVCB`、`PTR`、`TLSA`、`SPF`、`URI`）。 |
| **SSL/TLS 与证书** | 切换加密模式、配置边缘安全项（强制 HTTPS、自动重写、TLS 1.3、最低 TLS 版本），查看边缘证书包、Custom SSL 证书与 Origin CA 证书。 |
| **规则中心** | 统一管理 Page Rules 与全部 11 个阶段 Rulesets，可视化表达式构建器支持单行取反 `not (...)`、`cookie`/`referer`/`ASN`/`threat_score`、数值比较符与结构化 Snippets 配置。 |
| **流量与 DNS 分析** | 24h 小时级（`httpRequests1hGroups`）与多日趋势图、缓存命中率、缓存带宽占比、威胁拦截、HTTP 状态码与国家/地区 Top 分布，以及 DNS 查询分析。 |
| **Cloudflare 开发者平台** | 账户级免费额度仪表盘（Workers / D1 / Durable Objects 20:1 WebSocket 计费）、Workers 完整管理（Bindings、Cron、Custom Domains、Routes、部署历史、实时 Tail、删除）、Cloudflare Pages（部署重试/回滚）、D1 SQL 控制台、Workers KV 键值浏览与编辑、R2 存储桶、Durable Objects、WAE SQL 控制台、Turnstile 与 Zero Trust Access。 |
| **告警与跨账户总览** | 跨账户域名汇总、到期预警与多币种套餐费用估算；支持本地通知与 Webhook、Telegram、Bark、飞书、企业微信、钉钉多渠道推送。 |
| **AI 运维助手** | 基于 `AssistantKit` 的多会话工作区（Apple Intelligence + OpenAI / Claude / Gemini / DeepSeek / OpenRouter / Grok / Ollama / Magpie / 自定义兼容接口），提供 14 个只读工具与 11 个内联审批写工具、作用域优先跨会话记忆、一键附带域名快照/错误日志诊断、1 小时免审批实时徽章与收回，以及 Wirefilter / SQL 代码块快捷动作。 |
| **Cloudflare Skills** | 内置 9 套运维规范（新增账户免费额度与平台资源巡检），支持会话固定 Skill、Cloudflare 专属改写动作与导入自定义 `SKILL.md`。 |
| **小组件与快捷指令** | 内置 9 款桌面小组件（新增账户免费额度小组件），Siri / 快捷指令支持交互式域名选择器、SSL 模式切换与流量查询。 |
| **macOS 桌面与本地 MCP** | 原生 macOS 26 Tahoe Liquid Glass 控制台：可折叠平台侧边栏分组、`⌘K` 统一命令面板（域名 + 12 个云平台模块 + 快捷动作）、AI 与平台上下文检查器、D1/KV 原生双栏工作台，以及仅监听 `127.0.0.1` 的只读本地 MCP Server（Bearer 鉴权，9 个工具）。 |

## v1.1.0（Build 7）更新内容

- **新增完整 Cloudflare 开发者平台（iOS & macOS）**：双端新增「云平台」工作区，覆盖**账户免费额度与用量仪表盘**（Workers 100k/日、D1 读写行数、Durable Objects 含 20:1 WebSocket 计费核算）、**Workers 详情管理**（Bindings、Cron Triggers、Custom Domains、Routes、部署记录、实时 Tail 与删除）、**D1 Databases 交互式 SQL 控制台**、**Workers KV 前缀搜索与键值编辑**、**R2 Storage**、**Durable Objects**、**Cloudflare Pages**（重试与回滚）、**WAE SQL 控制台**、**Turnstile 人机验证**与**Zero Trust Access**。
- **AI 助手全面升级**：工具集扩展至 **14 个只读工具 + 11 个内联审批写工具**、新增 3 个端侧 `FoundationModels` 工具及第 9 套内置 Skill（账户免费额度与平台资源巡检）；接入实时工作区上下文感知与按域名/账户优先召回的跨会话记忆；输入栏 `+` 菜单支持一键**附带域名范围快照巡检**与**分析最近错误日志**；新增 1 小时免审批实时徽章（可随时收回）、Cloudflare 专属改写动作，以及 Markdown 代码块直达动作（`wirefilter` 一键生成 WAF 规则追问、`sql`/`wae` 复制并打开控制台）。
- **macOS 26 Tahoe 界面全面优化**：侧边栏 12 个平台资源重构为「观测与全局」「计算与边缘存储」「安全与零信任」三个可折叠分组，集成 AI 运行/待审批提示点与本地 MCP 状态胶囊；`⌘K` 升级为涵盖域名、云平台与快捷动作的统一命令面板；右侧检查器补齐 AI 助手与云平台上下文面板；域名顶栏与平台顶栏统一为 Liquid Glass 样式并支持一键 AI 诊断与 `⌘R` 刷新；D1 与 KV 在 macOS 上升级为原生双栏 `HSplitView` 工作台，同步优化设置窗口与菜单栏体验。
- **流量分析、规则引擎、安全备份、告警、MCP 与小组件**：24h 流量分析切换至小时级 `httpRequests1hGroups` 并新增 HTTP 状态码 / 来源国家分布与 DNS 查询分析；修复 macOS SSL 高级边缘设置加载并支持 Custom SSL / Origin CA 证书；Rulesets 可视化构建器新增单行取反 `not (...)`、`cookie`/`referer`/`ASN`/`threat_score` 与结构化 Snippets；新增域名 JSON 配置快照备份/对比/增量恢复、多渠道告警中心、跨账户总览与多币种成本估算、macOS 本地 MCP Server、账户免费额度小组件，以及 iOS 14 种 DNS 记录类型与多选批量操作。

## 支持语言

简体中文 · 繁體中文 · English · 日本語 · 한국어

## 隐私与安全

- 所有 Cloudflare API Token 与 AI API Key 均加密保存在本机系统 Keychain 中。
- Cloudflare 管理请求直连官方 `api.cloudflare.com`；可选的 macOS 本地 MCP Server 仅监听 `127.0.0.1`、启用 Bearer 鉴权且仅开放只读查询工具。
- 域名注册与到期查询仅对你主动查看的域名发起 RDAP / WHOIS（或自定义端点）查询。
- 选择远程 AI 服务商时，对话内容与工具查询结果会发送至该服务商；所有写操作默认需内联审批确认后才会执行。

## 联系

- X / Twitter：[@st7evechou](https://twitter.com/st7evechou)
- Telegram：[t.me/st7evee](https://t.me/st7evee)
