# SteveCFDNS

[English](README.md) · **简体中文**

为开发者与站点管理员打造的原生 iOS / iPadOS / macOS Cloudflare 管理客户端（SwiftUI），随时随地管理域名、DNS 记录、SSL/TLS、Rulesets、流量分析、Cloudflare 开发者平台（Workers / Pages / D1 / KV / R2 / Durable Objects / WAE / Turnstile / Zero Trust Access）、桌面小组件、本地 MCP 服务与 AI 运维助手。

> **分发仓库说明** — 本仓库仅用于发布编译后的安装包与说明文档，不包含最新源码更新。

## 下载

前往 [GitHub Releases](https://github.com/zxfccmm4/SteveCFDNS/releases/latest) 下载，或直接获取仓库根目录下的安装包：

| 项目 | iOS / iPadOS | macOS |
| :--- | :--- | :--- |
| 版本 | `v1.1.1`（Build `8`） | `v1.1.1`（Build `8`） |
| 安装包 | [`SteveCFDNS_v1.1.1_b8.ipa`](SteveCFDNS_v1.1.1_b8.ipa)（19.1 MB） | [`SteveCFDNS_v1.1.1_b8.dmg`](SteveCFDNS_v1.1.1_b8.dmg)（25.0 MB） |
| 架构 | `arm64`（支持 iPhone 与 iPad） | 通用二进制（`arm64` + `x86_64`） |
| 签名状态 | 未签名（Release 构建） | Ad-hoc 临时签名（Release 构建） |
| SHA-256 | `6dd41d0352b55ba29283a1f02e6e4bd919e3dd15c39630cfcde8848a7887d509` | `fb359ee61e8ec3e10d5c929e7a86699405300afbf531450259ecc09eab797edf` |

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
| **AI 运维助手** | 基于 `AssistantKit v0.2.0` 的多会话工作区（Apple Intelligence + OpenAI / Claude / Gemini / DeepSeek / OpenRouter / Grok / Ollama / Magpie / 自定义兼容接口），配备 macOS 原生 `NSTextView` 输入框、14 个只读工具与 11 个内联审批写工具、4 套 Cloudflare 对话模板、原生语音输入、外部 HTTP/SSE MCP 客户端、PDF/图片导入与隐私脱敏、对话长图导出、作用域优先跨会话记忆、一键附带域名快照/错误日志诊断、1 小时免审批实时徽章与收回，以及 Wirefilter / SQL 代码块快捷动作。 |
| **Cloudflare Skills** | 内置 9 套运维规范（新增账户免费额度与平台资源巡检），支持会话固定 Skill、Cloudflare 专属改写动作与导入自定义 `SKILL.md`。 |
| **小组件与快捷指令** | 内置 9 款桌面小组件（新增账户免费额度小组件），Siri / 快捷指令支持交互式域名选择器、SSL 模式切换与流量查询。 |
| **macOS 桌面与本地 MCP** | 原生 macOS 26 Tahoe Liquid Glass 控制台：可折叠平台侧边栏分组、`⌘K` 统一命令面板（域名 + 12 个云平台模块 + 快捷动作）、AI 与平台上下文检查器、D1/KV 原生双栏工作台，以及仅监听 `127.0.0.1` 的只读本地 MCP Server（Bearer 鉴权，9 个工具）。 |

## v1.1.1（Build 8）更新内容

- **升级至 `AssistantKit v0.2.0`**：
  - **macOS 原生 `NSTextView` 输入框与中文输入法修复**：将 macOS 输入框替换为原生 AppKit 多行编辑器，彻底修复中文 IME 组合态误提交、发送后草稿残留与 `⌘ + Return` 换行问题；支持切换 `Return` / `⌘ + Return` 发送快捷键、剪贴板粘贴图片与文件，以及大段文本自动转为附件。
  - **Cloudflare 专属对话模板、原生语音输入与外部 MCP 客户端**：新增 4 套 Cloudflare 运维模板（DNS 与 SSL 排障专家、Rulesets 与 WAF 规则工程师、Workers 与云平台架构师、安全与异常应急响应）；启用双端原生 `Speech` 语音输入（含 5 语种麦克风与语音识别权限说明）；macOS 助手偏好设置内集成零依赖 HTTP/SSE MCP 客户端。
  - **多模态附件、视觉护栏、长图导出与长推理优化**：支持 ImageIO 图片归一化与 EXIF/GPS 隐私清除、PDF 导入（提取文本或渲染页面图）、iOS 原生 `PhotosPicker`、按会话持久化草稿附件、非视觉模型发图拦截提示、15 分钟长推理流式超时与 Prompt Caching 开关、单条回复与整段对话 PNG 图片导出、macOS 快捷操作（`⌘N` / `⌘K` / `⌘.` / `⌘⇧C`），并修复 macOS Private Cloud Compute 权限检测。
- **全项目 5 语种多语言本地化补全（简体中文 · 繁體中文 · English · 日本語 · 한국어）**：
  - 重构 iOS、macOS、桌面小组件、快捷指令、云平台工作区、告警中心、跨账户总览、配置快照备份、本地 MCP 设置及 AI 审批卡片中的全部硬编码中文字符串，统一采用现代 `String(localized:)` / `LocalizedStringResource` 规范英文 Key。
  - 全面补全并校验主工程 `Localizable.xcstrings` 中全部 **838** 条活跃词条及账户免费额度小组件 **6** 条词条的 5 语种翻译，所有动态占位符均与编译器提取签名严格一致。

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
