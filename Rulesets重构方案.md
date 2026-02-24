# SteveCFDNS — Rulesets 模块重构方案

> 基于 Cloudflare 官方 Rules 产品体系 & Rulesets API，重新规划所有规则相关视图结构。

---

## 一、现状分析

### 1.1 当前视图结构

```
ZoneDetailView
├── FirewallListView          ← 独立模块，使用已废弃的 /firewall/rules API（只读）
├── PageRuleListView          ← 独立模块，使用旧版 /pagerules API
└── RulesetListView           ← 扁平列表，所有 rulesets 混在一起
    └── RulesetDetailView
        └── RuleEditView
```

### 1.2 当前支持的 Phase

| Phase | 是否支持 | 现状 |
|-------|---------|------|
| `http_request_firewall_custom` | ✅ | 在 RulesetListView 中，action 限于 block/challenge/log/skip |
| `http_request_origin` | ✅ | 有完整的可视化构建器（Origin Rule Builder）|
| `http_request_transform` | ✅ | 有 URI rewrite + header 编辑器 |
| `http_request_late_transform` | ✅ | 复用 transform 编辑器 |
| `http_config_settings` | ❌ | 缺失 — Configuration Rules |
| `http_redirect` | ❌ | 缺失 — Single Redirects |
| `http_request_cache_settings` | ❌ | 缺失 — Cache Rules |
| `http_ratelimit` | ❌ | 缺失 — Rate Limiting Rules |

### 1.3 核心问题

| 问题 | 影响 |
|------|------|
| **扁平列表，没有功能分类** | 用户看到一堆 rulesets，不知道哪个是什么用途 |
| **FirewallListView 使用废弃 API** | `/zones/{zone_id}/firewall/rules` 已被 Rulesets API 取代 |
| **PageRules 独立模块** | Page Rules 已被 Cloudflare 标记为 Legacy，应提示迁移 |
| **缺少多个重要规则类型** | Configuration Rules、Cache Rules、Redirects 等完全缺失 |
| **创建流程不够直观** | 用户需要先选 phase 才能创建规则，不符合 Cloudflare 官方的按功能分类思路 |
| **API 使用不精确** | 使用 `GET /rulesets` 获取全部，而非 `GET /rulesets/phases/{phase}` 按类型获取 |

---

## 二、Cloudflare 官方 Rules 产品体系

### 2.1 完整产品分类（按官方文档）

```
Cloudflare Rules
├── 🔧 Configuration Rules     — http_config_settings
├── 🔀 Transform Rules         — http_request_transform / http_request_late_transform
├── 🎯 Origin Rules            — http_request_origin
├── ↩️ Redirects (URL转发)      — http_request_redirect
├── 🗜️ Compression Rules       — http_response_compression
├── ⚠️ Custom Error Responses  — http_custom_errors
├── 📝 Snippets                — http_request_snippets (Business+)
├── ☁️ Cloud Connector         — (Enterprise only)
├── 🔗 URL Normalization       — (zone settings, 非 Rulesets API)
├── 📄 Page Rules              — (Legacy, /pagerules API)
│
├── [WAF 相关]
│   ├── 🛡️ Custom WAF Rules   — http_request_firewall_custom
│   └── ⏱️ Rate Limiting Rules — http_ratelimit
│
└── [Cache 相关]
    └── 📦 Cache Rules         — http_request_cache_settings
```

### 2.2 Rulesets API Phase 映射

| 功能 | Phase Name | API Endpoint | 操作方式 |
|------|-----------|-------------|---------|
| Configuration Rules | `http_config_settings` | `PUT /zones/{zone_id}/rulesets/phases/http_config_settings` | Phase-level entrypoint |
| Transform Rules (请求) | `http_request_transform` | `PUT /zones/{zone_id}/rulesets/phases/http_request_transform` | Phase-level entrypoint |
| Transform Rules (响应 Header) | `http_request_late_transform` | `PUT /zones/{zone_id}/rulesets/phases/http_request_late_transform` | Phase-level entrypoint |
| Origin Rules | `http_request_origin` | `PUT /zones/{zone_id}/rulesets/phases/http_request_origin` | Phase-level entrypoint |
| Single Redirects | `http_request_redirect` | `PUT /zones/{zone_id}/rulesets/phases/http_request_redirect` | Phase-level entrypoint |
| Compression Rules | `http_response_compression` | `PUT /zones/{zone_id}/rulesets/phases/http_response_compression` | Phase-level entrypoint |
| Custom Error Responses | `http_custom_errors` | `PUT /zones/{zone_id}/rulesets/phases/http_custom_errors` | Phase-level entrypoint |
| Custom WAF Rules | `http_request_firewall_custom` | `PUT /zones/{zone_id}/rulesets/phases/http_request_firewall_custom` | Phase-level entrypoint |
| Rate Limiting | `http_ratelimit` | `PUT /zones/{zone_id}/rulesets/phases/http_ratelimit` | Phase-level entrypoint |
| Cache Rules | `http_request_cache_settings` | `PUT /zones/{zone_id}/rulesets/phases/http_request_cache_settings` | Phase-level entrypoint |
| Snippets | `http_request_snippets` | `PUT /zones/{zone_id}/rulesets/phases/http_request_snippets` | Phase-level entrypoint |

> **关键 API 模式**: Cloudflare 推荐使用 **Phase-level entrypoint** 而非直接操作 ruleset ID。
> - 读取: `GET /zones/{zone_id}/rulesets/phases/{phase_name}`
> - 更新: `PUT /zones/{zone_id}/rulesets/phases/{phase_name}` (整体替换该 phase 的 rules)
> - 也可以继续使用 ruleset-level API 操作单条 rule

### 2.3 Rules 执行顺序（官方定义）

```
1. URL Normalization
2. Single Redirects
3. Bulk Redirects
4. Configuration Rules
5. Origin Rules
6. Request Header Transform Rules
7. WAF Custom Rules
8. WAF Rate Limiting Rules
9. WAF Managed Rules
10. Cache Rules
11. Response Header Transform Rules
12. Compression Rules
13. Custom Error Responses
14. Snippets
```

---

## 三、重构方案

### 3.1 新视图结构

```
ZoneDetailView (管理入口)
│
├── "Rules" (新入口，替代当前的 "Rulesets")
│   │
│   ├── RulesOverviewView (总览页)
│   │   ├── 执行顺序卡片
│   │   ├── 各分类快速入口 (NavigationLink)
│   │   └── 统计信息（各类规则数量）
│   │
│   ├── 🛡️ WAF & Security
│   │   ├── CustomWAFRulesView        — http_request_firewall_custom
│   │   │   └── WAFRuleEditView       — action: block/challenge/log/skip
│   │   └── RateLimitingRulesView     — http_ratelimit (新增)
│   │       └── RateLimitRuleEditView
│   │
│   ├── 🔀 Traffic
│   │   ├── OriginRulesView           — http_request_origin (已有，迁移)
│   │   │   └── OriginRuleEditView    — 复用现有 Origin Rule Builder
│   │   └── RedirectRulesView         — http_request_redirect (新增)
│   │       └── RedirectRuleEditView
│   │
│   ├── 🔧 Request/Response Modification
│   │   ├── TransformRulesView        — http_request_transform (已有，迁移)
│   │   │   └── TransformRuleEditView — 复用现有 URI rewrite + header 编辑器
│   │   ├── ResponseHeaderRulesView   — http_request_late_transform (已有，迁移)
│   │   │   └── (复用 TransformRuleEditView)
│   │   └── CompressionRulesView      — http_response_compression (新增)
│   │       └── CompressionRuleEditView
│   │
│   ├── ⚙️ Settings
│   │   ├── ConfigurationRulesView    — http_config_settings (新增)
│   │   │   └── ConfigRuleEditView
│   │   └── CustomErrorsView          — http_custom_errors (新增)
│   │       └── CustomErrorEditView
│   │
│   ├── 📦 Cache
│   │   └── CacheRulesView            — http_request_cache_settings (新增)
│   │       └── CacheRuleEditView
│   │
│   └── 📄 Legacy
│       └── PageRulesView             — /pagerules (已有，迁移)
│           └── 显示迁移提示 Banner
│
├── (移除) FirewallListView  → 合并入 WAF & Security
├── (移除) PageRuleListView  → 移入 Rules > Legacy
└── (移除) RulesetListView   → 拆分为上述各功能视图
```

### 3.2 ZoneDetailView 入口变更

**现在 (Before)**:
```
管理
├── DNS 记录
├── SSL/TLS
├── 流量分析
├── Page Rules        ← 单独入口
├── 防火墙规则        ← 单独入口（废弃 API）
├── Workers
└── Rulesets          ← 单独入口（扁平列表）
```

**重构后 (After)**:
```
管理
├── DNS 记录
├── SSL/TLS
├── 流量分析
├── Rules (规则中心)   ← 统一入口，替代 Page Rules + 防火墙 + Rulesets
├── Workers
```

> 将 3 个散落的入口合并为 1 个 "规则中心"，内部再按功能分类。

---

## 四、文件结构规划

### 4.1 新目录结构

```
Features/Rules/                              ← 新的顶层模块（替代 Features/Rulesets/）
│
├── Overview/
│   ├── Views/
│   │   └── RulesOverviewView.swift          ← 总览页（分类入口 + 执行顺序 + 统计）
│   └── ViewModels/
│       └── RulesOverviewViewModel.swift      ← 聚合所有 phase 的规则数量
│
├── WAF/
│   ├── Views/
│   │   ├── CustomWAFRulesView.swift          ← 自定义 WAF 规则列表
│   │   ├── WAFRuleEditView.swift             ← WAF 规则编辑（block/challenge/log/skip）
│   │   ├── RateLimitingRulesView.swift       ← (新增) 速率限制规则列表
│   │   └── RateLimitRuleEditView.swift       ← (新增) 速率限制规则编辑
│   └── ViewModels/
│       ├── CustomWAFRulesViewModel.swift
│       └── RateLimitingRulesViewModel.swift
│
├── Traffic/
│   ├── Views/
│   │   ├── OriginRulesView.swift             ← 迁移自 Rulesets（Origin 相关）
│   │   ├── OriginRuleEditView.swift          ← 迁移自 RuleEditView（Origin Builder 部分）
│   │   ├── RedirectRulesView.swift           ← (新增) Single Redirects 列表
│   │   └── RedirectRuleEditView.swift        ← (新增) Redirect 规则编辑
│   └── ViewModels/
│       ├── OriginRulesViewModel.swift
│       └── RedirectRulesViewModel.swift
│
├── Transform/
│   ├── Views/
│   │   ├── TransformRulesView.swift          ← 迁移自 Rulesets（Transform 相关）
│   │   ├── TransformRuleEditView.swift       ← 迁移自 RuleEditView（URI rewrite + header）
│   │   ├── ResponseHeaderRulesView.swift     ← late_transform 规则列表
│   │   ├── CompressionRulesView.swift        ← (新增)
│   │   └── CompressionRuleEditView.swift     ← (新增)
│   └── ViewModels/
│       ├── TransformRulesViewModel.swift
│       ├── ResponseHeaderRulesViewModel.swift
│       └── CompressionRulesViewModel.swift
│
├── Settings/
│   ├── Views/
│   │   ├── ConfigurationRulesView.swift      ← (新增)
│   │   ├── ConfigRuleEditView.swift          ← (新增)
│   │   ├── CustomErrorsView.swift            ← (新增)
│   │   └── CustomErrorEditView.swift         ← (新增)
│   └── ViewModels/
│       ├── ConfigurationRulesViewModel.swift
│       └── CustomErrorsViewModel.swift
│
├── Cache/
│   ├── Views/
│   │   ├── CacheRulesView.swift              ← (新增)
│   │   └── CacheRuleEditView.swift           ← (新增)
│   └── ViewModels/
│       └── CacheRulesViewModel.swift
│
├── Legacy/
│   ├── Views/
│   │   ├── PageRulesView.swift               ← 迁移自 Features/PageRules/
│   │   └── PageRuleEditView.swift            ← 迁移自 Features/PageRules/
│   └── ViewModels/
│       └── PageRulesViewModel.swift          ← 迁移自 Features/PageRules/
│
└── Shared/
    ├── ExpressionEditorView.swift            ← 提取自 RuleEditView 中的通用表达式编辑器
    ├── ExpressionTextView.swift              ← 提取 UITextView 封装
    ├── ExpressionToolbar.swift               ← 提取 bottom toolbar (field/operator/value tokens)
    ├── ExpressionValidator.swift             ← 提取表达式校验逻辑
    ├── ConditionBuilderView.swift            ← 提取可视化条件构建器
    ├── CountrySelectorSheet.swift            ← 提取国家选择器
    ├── RuleToggleRow.swift                   ← 通用的规则行（action badge + enabled + expression）
    ├── RulesetPhasePresentation.swift        ← 迁移 + 扩展 phase 展示信息
    ├── RulesetActionPresentation.swift       ← 迁移 + 扩展 action 展示信息
    ├── RulesExecutionOrderView.swift         ← 迁移执行顺序卡片
    └── RulesetActionParametersCodec.swift    ← 迁移 JSON 编解码工具
```

### 4.2 需要删除/合并的旧文件

| 旧文件 | 处置 |
|--------|------|
| `Features/Rulesets/` (整个目录) | 拆分迁移到 `Features/Rules/` 各子模块 |
| `Features/Firewall/` (整个目录) | 合并到 `Features/Rules/WAF/`（废弃旧 API） |
| `Features/PageRules/` (整个目录) | 迁移到 `Features/Rules/Legacy/` |
| `Repositories/FirewallRepository.swift` | 删除（废弃 API） |
| `Repositories/PageRuleRepository.swift` | 迁移到 Legacy 保留 |

---

## 五、API 层改造

### 5.1 新增 APIEndpoint（Phase-level）

```swift
enum APIEndpoint {
    // MARK: - Rules (Phase-level Entrypoints) — 新增
    
    /// 获取指定 phase 的 ruleset（含所有 rules）
    case getPhaseRuleset(zoneId: String, phase: RulesetPhase)
    
    /// 更新指定 phase 的 ruleset（整体替换 rules 数组）
    case updatePhaseRuleset(zoneId: String, phase: RulesetPhase, body: PhaseRulesetUpdateBody)
    
    /// 在指定 phase 中添加一条 rule
    case createPhaseRule(zoneId: String, phase: RulesetPhase, body: RulesetRuleCreateBody)
    
    /// 更新指定 phase 中的一条 rule
    case updatePhaseRule(zoneId: String, phase: RulesetPhase, ruleId: String, body: RulesetRuleUpdateBody)
    
    /// 删除指定 phase 中的一条 rule
    case deletePhaseRule(zoneId: String, phase: RulesetPhase, ruleId: String)
}
```

### 5.2 新增 RulesetPhase 枚举

```swift
/// 所有 Cloudflare Rulesets 支持的 Phase
enum RulesetPhase: String, CaseIterable, Codable, Sendable {
    // Configuration
    case configSettings = "http_config_settings"
    
    // Transform
    case requestTransform = "http_request_transform"
    case lateTransform = "http_request_late_transform"
    case responseCompression = "http_response_compression"
    
    // Traffic Routing
    case origin = "http_request_origin"
    case redirect = "http_request_redirect"
    
    // Security (WAF)
    case firewallCustom = "http_request_firewall_custom"
    case rateLimit = "http_ratelimit"
    
    // Cache
    case cacheSettings = "http_request_cache_settings"
    
    // Custom Errors
    case customErrors = "http_custom_errors"
    
    // Advanced
    case snippets = "http_request_snippets"
}
```

### 5.3 API Path 规则

```swift
// Phase-level entrypoint path
var path: String {
    switch self {
    case .getPhaseRuleset(let zoneId, let phase):
        "zones/\(zoneId)/rulesets/phases/\(phase.rawValue)"
    case .updatePhaseRuleset(let zoneId, let phase, _):
        "zones/\(zoneId)/rulesets/phases/\(phase.rawValue)"
    case .createPhaseRule(let zoneId, let phase, _):
        "zones/\(zoneId)/rulesets/phases/\(phase.rawValue)/rules"
    case .updatePhaseRule(let zoneId, let phase, let ruleId, _):
        "zones/\(zoneId)/rulesets/phases/\(phase.rawValue)/rules/\(ruleId)"
    case .deletePhaseRule(let zoneId, let phase, let ruleId):
        "zones/\(zoneId)/rulesets/phases/\(phase.rawValue)/rules/\(ruleId)"
    // ...保留旧的 ruleset-level API 用于兼容...
    }
}
```

### 5.4 Repository 改造

```swift
/// 通用的 Phase-based Rules Repository
/// 每个视图实例化时传入对应的 phase
@Observable
final class PhaseRulesRepository {
    private let apiClient: CloudflareAPIClient
    let zoneId: String
    let phase: RulesetPhase
    
    private(set) var rules: [RulesetRule] = []
    private(set) var rulesetId: String?    // phase entrypoint 返回的 ruleset id
    private(set) var isLoading = false
    private(set) var error: Error?
    
    init(apiClient: CloudflareAPIClient, zoneId: String, phase: RulesetPhase) {
        self.apiClient = apiClient
        self.zoneId = zoneId
        self.phase = phase
    }
    
    func fetchRules() async { ... }
    func createRule(_ body: RulesetRuleCreateBody) async throws { ... }
    func updateRule(ruleId: String, body: RulesetRuleUpdateBody) async throws { ... }
    func deleteRule(ruleId: String) async throws { ... }
    func reorderRules(_ ruleIds: [String]) async throws { ... }
}
```

> **核心变化**：从"先列出所有 rulesets → 选择一个 → 查看 rules"的两级结构，
> 变为"按 phase 直接获取该类型的所有 rules"的一级结构。更扁平、更直观。

### 5.5 保留的旧 API

| 旧 API | 保留原因 |
|--------|---------|
| `GET /zones/{zone_id}/rulesets` | RulesOverviewView 中统计各类规则数量 |
| `GET /zones/{zone_id}/pagerules` | Legacy Page Rules 功能 |
| `POST/PUT/DELETE /zones/{zone_id}/pagerules/{id}` | Legacy Page Rules CRUD |

### 5.6 废弃的旧 API

| 旧 API | 替代方案 |
|--------|---------|
| `GET /zones/{zone_id}/firewall/rules` | → `GET /zones/{zone_id}/rulesets/phases/http_request_firewall_custom` |

---

## 六、各功能视图详细设计

### 6.1 RulesOverviewView（总览页）

```
┌────────────────────────────────────┐
│  📋 Rules Overview                 │
│                                    │
│  ┌─────────────────────────────┐   │
│  │ 🔢 执行顺序                  │   │
│  │ 1. URL Normalization        │   │
│  │ 2. Redirects                │   │
│  │ 3. Configuration Rules      │   │
│  │ 4. Origin Rules             │   │
│  │ ...                         │   │
│  └─────────────────────────────┘   │
│                                    │
│  ── WAF & Security ──              │
│  🛡️ Custom WAF Rules      12 条 → │
│  ⏱️ Rate Limiting           3 条 → │
│                                    │
│  ── Traffic ──                     │
│  🎯 Origin Rules            5 条 → │
│  ↩️ Redirects               8 条 → │
│                                    │
│  ── Transform ──                   │
│  🔀 URL Rewrite Rules      4 条 → │
│  📋 Response Headers        2 条 → │
│  🗜️ Compression Rules      0 条 → │
│                                    │
│  ── Settings ──                    │
│  ⚙️ Configuration Rules    3 条 → │
│  ⚠️ Custom Errors           1 条 → │
│                                    │
│  ── Cache ──                       │
│  📦 Cache Rules             6 条 → │
│                                    │
│  ── Legacy ──                      │
│  📄 Page Rules              2 条 → │
│  ⚠️ Page Rules 已不推荐使用        │
└────────────────────────────────────┘
```

### 6.2 每个功能视图的通用布局

```
┌────────────────────────────────────┐
│  🛡️ Custom WAF Rules              │
│                                    │
│  ┌─────────────────────────────┐   │
│  │ ℹ️ 说明卡片                  │   │
│  │ 自定义 WAF 规则用于过滤和控制 │   │
│  │ 传入 Zone 的请求...          │   │
│  │ 执行顺序: #7                 │   │
│  └─────────────────────────────┘   │
│                                    │
│  Rule 1                            │
│  ┌─────────────────────────────┐   │
│  │ [BLOCK] ────── ✅ Enabled   │   │
│  │ ip.geoip.country eq "XX"    │   │
│  │ 描述: Block country XX      │   │
│  └─────────────────────────────┘   │
│                                    │
│  Rule 2                            │
│  ┌─────────────────────────────┐   │
│  │ [CHALLENGE] ── ✅ Enabled   │   │
│  │ http.request.uri.path ...   │   │
│  │ 描述: Challenge admin       │   │
│  └─────────────────────────────┘   │
│                                    │
│  ＋ 添加规则                       │
└────────────────────────────────────┘
```

### 6.3 各规则类型的 Action & Action Parameters

#### WAF Custom Rules (`http_request_firewall_custom`)

| Action | Action Parameters | 说明 |
|--------|------------------|------|
| `block` | `response: { status_code, content, content_type }` | 阻止请求并返回自定义响应 |
| `challenge` | — | 显示验证码 |
| `js_challenge` | — | JS 验证 |
| `managed_challenge` | — | Cloudflare 智能验证 |
| `skip` | `ruleset: "current"`, `phases: [...]` | 跳过后续规则/阶段 |
| `log` | — | 仅记录，不执行动作 |

#### Origin Rules (`http_request_origin`)

| Action | Action Parameters | 说明 |
|--------|------------------|------|
| `route` | `origin: { host, port }, host_header, sni: { value }` | 路由到指定源站 |

#### Transform Rules (`http_request_transform`)

| Action | Action Parameters | 说明 |
|--------|------------------|------|
| `rewrite` | `uri: { path: { value }, query: { value } }, headers: { ... }` | 重写 URI 和请求头 |

#### Single Redirects (`http_request_redirect`) — 新增

| Action | Action Parameters | 说明 |
|--------|------------------|------|
| `redirect` | `from_value: { target_url: { value, expression }, status_code, preserve_query_string }` | URL 跳转 |

#### Configuration Rules (`http_config_settings`) — 新增

| Action | Action Parameters | 说明 |
|--------|------------------|------|
| `set_config` | `bic, email_obfuscation, mirage, ssl, security_level, ...` | 覆盖 zone 设置 |

#### Cache Rules (`http_request_cache_settings`) — 新增

| Action | Action Parameters | 说明 |
|--------|------------------|------|
| `set_cache_settings` | `browser_ttl, edge_ttl, cache_key, serve_stale, ...` | 自定义缓存行为 |

#### Compression Rules (`http_response_compression`) — 新增

| Action | Action Parameters | 说明 |
|--------|------------------|------|
| `compress_response` | `algorithms: ["zstd", "br", "gzip", "auto"]` | 设置压缩算法 |

#### Rate Limiting (`http_ratelimit`) — 新增

| Action | Action Parameters | 说明 |
|--------|------------------|------|
| `block` | `response: { status_code, content, content_type }` | 触发限制后阻止 |
| `challenge` | — | 触发限制后验证 |
| `log` | — | 仅记录 |

Rate Limiting 规则的额外字段:
```json
{
  "ratelimit": {
    "characteristics": ["ip.src", "cf.colo.id"],
    "period": 60,
    "requests_per_period": 100,
    "mitigation_timeout": 600,
    "counting_expression": "true",
    "requests_to_origin": true
  }
}
```

---

## 七、实施步骤

### Phase 1: 基础架构 (预计 2-3 天)

- [ ] 创建 `Features/Rules/` 目录结构
- [ ] 新增 `RulesetPhase` 枚举
- [ ] 新增 Phase-level API endpoints (`getPhaseRuleset`, `createPhaseRule`, etc.)
- [ ] 创建通用 `PhaseRulesRepository`
- [ ] 提取 `Shared/` 组件：
  - [ ] `ExpressionEditorView` (从 RuleEditView 提取)
  - [ ] `ExpressionTextView` (从 RuleEditView 提取)
  - [ ] `ExpressionToolbar` (从 RuleEditView 提取)
  - [ ] `ExpressionValidator` (从 RuleEditView 提取)
  - [ ] `ConditionBuilderView` (从 RuleEditView 提取)
  - [ ] `CountrySelectorSheet` (从 RuleEditView 提取)
  - [ ] `RuleToggleRow` (通用规则行)
  - [ ] 迁移 `RulesetPhasePresentation` → 扩展支持全部 phase
  - [ ] 迁移 `RulesetActionPresentation` → 扩展支持全部 action
  - [ ] 迁移 `RulesetActionParametersCodec`

### Phase 2: 迁移现有功能 (预计 2-3 天)

- [ ] 创建 `RulesOverviewView` 总览页
- [ ] 迁移 Custom WAF Rules: `RulesetListView` (firewall_custom phase) → `WAF/CustomWAFRulesView`
- [ ] 迁移 Origin Rules: `RulesetListView` (origin phase) → `Traffic/OriginRulesView`
- [ ] 迁移 Transform Rules: `RulesetListView` (transform phase) → `Transform/TransformRulesView`
- [ ] 迁移 Late Transform: `RulesetListView` (late_transform phase) → `Transform/ResponseHeaderRulesView`
- [ ] 迁移 Page Rules: `Features/PageRules/` → `Rules/Legacy/PageRulesView`
- [ ] 废弃 `Features/Firewall/` (旧 API)，WAF 功能由新模块接管
- [ ] 修改 `ZoneDetailView`：合并 3 个入口为 1 个 "规则中心"

### Phase 3: 新增功能 (预计 3-5 天)

- [ ] 新增 Single Redirects 视图 + 编辑器
- [ ] 新增 Configuration Rules 视图 + 编辑器
- [ ] 新增 Cache Rules 视图 + 编辑器
- [ ] 新增 Rate Limiting Rules 视图 + 编辑器
- [ ] 新增 Compression Rules 视图 + 编辑器
- [ ] 新增 Custom Errors 视图 + 编辑器

### Phase 4: 优化 & 清理 (预计 1-2 天)

- [ ] 删除 `Features/Rulesets/` 旧目录
- [ ] 删除 `Features/Firewall/` 旧目录
- [ ] 删除 `Features/PageRules/` 旧目录
- [ ] 删除 `Repositories/FirewallRepository.swift`
- [ ] 更新 L10n 本地化 key（新增 + 清理无用的）
- [ ] 更新 `RulesetRepository` → 仅保留 overview 统计用途，或完全替换为 `PhaseRulesRepository`
- [ ] 清理 `APIEndpoint` 中废弃的 firewall 相关 case
- [ ] 添加 Page Rules Legacy 迁移提示 Banner

---

## 八、关键决策记录

### Q1: 为什么用 Phase-level API 而非继续用 Ruleset-level API？

**答**: Cloudflare 官方推荐使用 Phase entrypoint。Phase-level API 的优势:
1. 每个 phase 对应一个确定的 ruleset（zone-level），不需要先 list 再找
2. 更简洁的 URL：`/phases/http_request_origin` 而非 `/rulesets/{找到的ID}`
3. 如果 phase 还没有 ruleset，GET 会返回空 ruleset（而非 404），更好处理
4. 官方 dashboard 就是按 phase 组织的

### Q2: 是否完全移除旧的 Ruleset-level API？

**答**: 不完全移除。保留 `GET /rulesets` 用于 Overview 页面统计各类规则数量（一次请求获取全部），但各功能模块内部改用 Phase-level API。

### Q3: Firewall 旧 API 如何处理？

**答**: `GET /zones/{zone_id}/firewall/rules` 是 Cloudflare 的旧版 Firewall Rules API，已被 Rulesets API 的 `http_request_firewall_custom` phase 取代。直接废弃旧模块，新模块使用 Rulesets API。

### Q4: RuleEditView 太大了（2146行），如何处理？

**答**: Phase 1 中将其拆分为:
- `ExpressionEditorView` — 通用表达式编辑（各规则类型共用）
- `OriginRuleEditView` — Origin Route 专用构建器
- `TransformRuleEditView` — Transform Rewrite 专用构建器
- `WAFRuleEditView` — WAF 规则专用（action 选择 + expression）
- 各新增类型各自的 EditView

### Q5: Page Rules 是否保留创建/编辑功能？

**答**: 保留，但添加迁移提示。Cloudflare 尚未完全移除 Page Rules API，部分用户仍在使用。在 Legacy 模块中显示 Banner 提醒用户使用新的 Rules 功能替代。

---

## 九、补充：RulesetPhasePresentation 扩展

```swift
enum RulesetPhasePresentation {
    static func sortIndex(for phase: String) -> Int {
        switch phase {
        case "http_request_redirect": 0
        case "http_config_settings": 1
        case "http_request_origin": 2
        case "http_request_transform": 3
        case "http_request_firewall_custom": 4
        case "http_ratelimit": 5
        case "http_request_cache_settings": 6
        case "http_request_late_transform": 7
        case "http_response_compression": 8
        case "http_custom_errors": 9
        case "http_request_snippets": 10
        default: 99
        }
    }

    static func title(for phase: String) -> String {
        switch phase {
        case "http_config_settings": "Configuration Rules"
        case "http_request_transform": "URL Rewrite Rules"
        case "http_request_late_transform": "Response Header Rules"
        case "http_request_origin": "Origin Rules"
        case "http_request_redirect": "Redirects"
        case "http_response_compression": "Compression Rules"
        case "http_custom_errors": "Custom Errors"
        case "http_request_firewall_custom": "Custom WAF Rules"
        case "http_ratelimit": "Rate Limiting"
        case "http_request_cache_settings": "Cache Rules"
        case "http_request_snippets": "Snippets"
        default: phase
        }
    }

    static func icon(for phase: String) -> String {
        switch phase {
        case "http_config_settings": "gearshape.2"
        case "http_request_transform": "wand.and.rays"
        case "http_request_late_transform": "arrow.up.doc"
        case "http_request_origin": "point.3.connected.trianglepath.dotted"
        case "http_request_redirect": "arrow.uturn.right"
        case "http_response_compression": "archivebox"
        case "http_custom_errors": "exclamationmark.triangle"
        case "http_request_firewall_custom": "shield.lefthalf.filled"
        case "http_ratelimit": "speedometer"
        case "http_request_cache_settings": "internaldrive"
        case "http_request_snippets": "curlybraces"
        default: "line.3.horizontal.decrease.circle"
        }
    }

    static func subtitle(for phase: String) -> String {
        switch phase {
        case "http_config_settings": "Override zone settings for matching requests"
        case "http_request_transform": "Rewrite URI path, query string, and request headers"
        case "http_request_late_transform": "Modify response headers before reaching visitors"
        case "http_request_origin": "Customize origin server, port, host header, and SNI"
        case "http_request_redirect": "Forward visitors to a different URL"
        case "http_response_compression": "Configure compression algorithms for responses"
        case "http_custom_errors": "Return custom content for error responses"
        case "http_request_firewall_custom": "Block, challenge, or log requests based on expressions"
        case "http_ratelimit": "Set rate limits and actions when thresholds are exceeded"
        case "http_request_cache_settings": "Control caching behavior, TTL, and cache keys"
        case "http_request_snippets": "Execute custom JavaScript at the edge"
        default: "Rules for this phase"
        }
    }
}
```

---

## 十、风险与注意事项

| 风险 | 应对 |
|------|------|
| Phase-level API 对于未创建过规则的 phase 可能返回 404 | 需要处理 404 为空列表，而非错误 |
| 旧版 Firewall Rules 可能仍有用户数据 | 迁移时做一次数据读取提示 |
| Page Rules API 未来可能被 Cloudflare 移除 | 已放入 Legacy 模块，加 Banner 提醒 |
| RuleEditView 拆分后需确保各场景测试覆盖 | 现有 `RulesetsUITest.swift` 需要同步更新 |
| 新增规则类型的 action_parameters 结构各不相同 | 每种类型单独的 EditView，不做过度抽象 |
| Token 权限不足时的错误处理 | 各 ViewModel 需统一处理 403，提示用户开启对应权限 |
