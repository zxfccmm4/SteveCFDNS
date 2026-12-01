# SteveCFDNS

[English](README.md) · **简体中文**

为开发者与站点管理员打造的原生 iOS / iPadOS / macOS Cloudflare 管理客户端（SwiftUI），随时随地管理域名、DNS 记录、SSL/TLS、规则、缓存、流量分析、桌面小组件与 AI 运维助手。

> **分发仓库说明** — 本仓库仅用于发布编译后的安装包与说明文档，不包含源码。

## 下载

前往 [GitHub Releases](https://github.com/zxfccmm4/SteveCFDNS/releases/latest) 下载，或直接获取仓库根目录下的安装包：

| 项目 | iOS / iPadOS | macOS |
| :--- | :--- | :--- |
| 版本 | `v1.0.3`（Build `4`） | `v1.0.3`（Build `4`） |
| 安装包 | [`SteveCFDNS_v1.0.3_b4.ipa`](SteveCFDNS_v1.0.3_b4.ipa)（19.9 MB） | [`SteveCFDNS_v1.0.3_b4.dmg`](SteveCFDNS_v1.0.3_b4.dmg)（27.3 MB） |
| 架构 | `arm64`（支持 iPhone 与 iPad） | 通用二进制（`arm64` + `x86_64`） |
| 签名状态 | 未签名（Release 构建） | Ad-hoc 临时签名（Release 构建） |
| SHA-256 | `4b56ede82b5c2cf77aa61fdca209761dac007ac4a50d65886ddb746c2d12f605` | `0773459c916a82b2e6d320930c1cb540a566131630baf7029dd9759c685f4855` |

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
| **域名管理（Zones）** | 查看 Zone 状态、名称服务器与套餐信息，切换开发模式，一键全站或按 URL 清理缓存，查询域名注册/到期时间并导出日历提醒。 |
| **DNS 记录** | 完整的增删改查、搜索、筛选、导入与导出（支持 `A`、`AAAA`、`CNAME`、`MX`、`TXT`、`NS` 等常见类型及 Cloudflare 代理开关）。 |
| **SSL/TLS** | 查看并切换加密模式，检查边缘证书包详情与状态。 |
| **规则中心** | 统一管理 Page Rules、WAF / 防火墙自定义规则以及各阶段 Rulesets。 |
| **流量分析** | 请求数、页面浏览、访客与带宽趋势，并新增缓存命中率、缓存带宽占比与威胁拦截统计。 |
| **Workers** | 只读查看当前账户已部署的 Cloudflare Workers 脚本。 |
| **AI 助手** | 多会话 AI 工作区，支持端侧 Apple 智能与私有云计算（Private Cloud Compute），也支持远程服务商（OpenAI、Anthropic Claude、Google Gemini、DeepSeek、OpenRouter、xAI Grok、Ollama、Magpie 及自定义 OpenAI / Anthropic 兼容接口）。支持全文历史搜索、思考过程折叠、工具执行卡片、域名作用域过滤，所有写操作均需会话级人工确认卡片。 |
| **Cloudflare Skills** | 内置 8 套运维规范：DNS 迁移审计、SSL/TLS 加固、缓存调优、WAF 威胁排查、Workers 巡检、全账户健康巡检、邮件解析与防伪造审计、页面规则现代化迁移，支持按会话固定 Skill 与导入自定义 `SKILL.md`。 |
| **桌面小组件** | 内置 8 款 WidgetKit 小组件：域名状态、流量概览、流量指标、流量趋势、站点健康、站点监控、多站点对比、重点域名高亮。 |
| **Siri 与快捷指令** | 支持通过快捷指令或语音清除 Zone 缓存、列出 Zone、创建 DNS 记录、切换开发模式。 |
| **多账户与权限诊断** | 支持保存并切换多个 Cloudflare API Token（系统 Keychain 加密存储），一键检测 Token 缺失权限并给出修复建议；基于 SwiftData 的本地离线缓存与过期提示。 |
| **macOS 体验优化** | 可折叠会话历史侧边栏、原生 Markdown 导出、消息悬停快捷操作、工具栏快捷模型切换、可搜索的模型选择器（含厂商筛选与推荐标记）。 |

## v1.0.3（Build 4）更新内容

- **全面切换至 AssistantKit AI 工作区**：使用 [`AssistantKit`](https://github.com/zxfccmm4/AssistantKit)（`AssistantKit` + `AssistantUI`）替换 macOS 与 iOS/iPadOS 原有自研 AI 助手引擎与界面，带来更平滑的流式输出、滚动上下文压缩、Ask / Agent 双模式切换、调用链 Trace 视图、多类型附件以及粒子消散动效。
- **Cloudflare 工具集与分级风险审批**：全部 14 个 Cloudflare 运维工具（8 个只读查询 + 6 个写操作）迁移至 `AssistantTool` 协议，支持结构化风险评级（修改 / 高风险破坏性）、输入框内联审批卡片与会话级 1 小时临时信任授权。
- **完整保留 Skills、域名范围与端侧智能**：保留全部 8 套内置 Cloudflare Skills（支持 `SKILL.md` 导入与渐进加载）、按对话隔离的域名/账户范围筛选胶囊、Apple 智能端侧与私有云计算工具以及独立的 AI 日志摘要功能。
- **统一设置页与底部悬浮入口**：iOS 设置页与 macOS AI 设置页切换至 `AssistantUI` 服务商与 Skills 管理界面，iOS 26.1+ 适配 `.assistantBottomAccessory` 悬浮快捷输入条。

## 支持语言

简体中文 · 繁體中文 · English · 日本語 · 한국어

## 隐私与安全

- 所有 Cloudflare API Token 均保存在本机系统 Keychain 中。
- Cloudflare 管理请求直连官方 `api.cloudflare.com`。
- 域名注册与到期查询仅对你主动查看的域名发起 RDAP / WHOIS 查询。
- 选择远程 AI 服务商时，对话内容与工具查询结果会发送至该服务商；所有写操作仍需人工确认后才会执行。

## 联系

- X / Twitter：[@st7evechou](https://twitter.com/st7evechou)
- Telegram：[t.me/st7evee](https://t.me/st7evee)
