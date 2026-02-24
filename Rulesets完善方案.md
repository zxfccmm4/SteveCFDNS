# Rulesets 完善方案

> 基于 2026-02-12 全面调研，覆盖代码库分析 + Cloudflare API 文档

---

## 目录

- [一、当前状态](#一当前状态)
- [二、完善方向总览](#二完善方向总览)
- [三、方向 1：RuleEditView 新 Action 表单](#三方向-1ruleeditview-新-action-表单)
- [四、方向 2：规则排序（拖拽）](#四方向-2规则排序拖拽)
- [五、方向 3：规则快速开关](#五方向-3规则快速开关)
- [六、方向 4：搜索与筛选](#六方向-4搜索与筛选)
- [七、方向 5：清理废弃代码](#七方向-5清理废弃代码)
- [八、实施顺序与依赖关系](#八实施顺序与依赖关系)

---

## 一、当前状态

### 已完成

| 模块 | 状态 | 关键文件 |
|------|------|---------|
| RulesetPhase 枚举（11 个 Phase + 6 分类） | ✅ | `Models/API/RulesetPhase.swift` |
| Phase-level API 端点（CRUD） | ✅ | `Core/Network/APIEndpoint.swift` |
| PhaseRulesRepository 数据层 | ✅ | `Repositories/PhaseRulesRepository.swift` |
| RulesOverviewView 规则中心入口 | ✅ | `Features/Rules/Overview/` |
| PhaseRulesListView 通用规则列表 | ✅ | `Features/Rules/PhaseRules/` |
| ZoneDetailView 合并为单一入口 | ✅ | `Features/Zones/Views/ZoneDetailView.swift` |
| PageRules 降级为旧版入口 | ✅ | RulesOverviewView Legacy Section |
| 旧模块清理（Firewall/Rulesets） | ✅ | 已删除 8 文件 |

### RuleEditView 现有架构（关键理解）

**文件**：`Features/Rules/Shared/RuleEditView.swift`（2146 行）

**Action 处理流程**：
```
actionOptions（行 57-65）→ Picker 选择 → isXXXMode 判断 → 专属表单 Section → buildXXXActionParameters() → 提交
```

**当前支持的 Action**：
| Action | Phase | 表单类型 | 关键代码位置 |
|--------|-------|---------|------------|
| block | firewall_custom | 无参数 | 默认 |
| challenge / js_challenge / managed_challenge | firewall_custom | 无参数 | 默认 |
| log | firewall_custom | 无参数 | 默认 |
| skip | firewall_custom | 通用 JSON 编辑器 | 默认 |
| route | http_request_origin | **专属表单**（Origin Host/Port/Header/SNI） | 行 297-468 |
| rewrite | transform phases | **专属表单**（URI 路径/查询 + Header 改写） | 行 487-540 |

**扩展插入点**：
| 位置 | 行号 | 用途 |
|------|------|------|
| `actionOptions` 计算属性 | 57-65 | 为新 Phase 返回对应 action 列表 |
| `isXXXMode` 模式检测 | 71-77 | 新增 `isRedirectMode`、`isConfigMode` 等 |
| 表单 Section 渲染 | 297-468 之后 | 新 action 的配置表单 |
| `buildActionParameters()` | 1415-1422 | 新增 `buildRedirectActionParameters()` 等构建器 |
| `onAppear` 字段填充 | 600-617 | 编辑模式下解析已有参数填充表单 |
| `onChange(of: action)` | 619-625 | action 切换时清空旧参数 |

---

## 二、完善方向总览

| # | 方向 | 复杂度 | 优先级 | 预估改动量 |
|---|------|--------|--------|-----------|
| 1 | RuleEditView 新 Action 表单 | 🔴 高 | P0 | ~800 行新增 |
| 2 | 规则排序（拖拽） | 🟡 中 | P1 | ~120 行 |
| 3 | 规则快速开关 | 🟢 低 | P1 | ~60 行 |
| 4 | 搜索与筛选 | 🟡 中 | P2 | ~80 行 |
| 5 | 清理废弃代码 | 🟢 低 | P2 | 纯删除 |

**依赖关系**：方向 3 和 4 依赖方向 2（需要先完善 ViewModel 的批量更新能力）；方向 5 独立。

---

## 三、方向 1：RuleEditView 新 Action 表单

### 3.1 需要新增的 Action（共 5 个）

> `execute`（Snippets）暂不支持 — Snippets 需要先创建 snippet 代码，
> 涉及完整的代码编辑器 + 独立 API（/zones/{zone_id}/snippets），超出当前范围。

#### 3.1.1 `redirect`（重定向规则）

**Phase**：`http_request_dynamic_redirect`

**API action_parameters 结构**：
```json
{
  "from_value": {
    "target_url": {
      "value": "https://example.com/new-path"    // 静态 URL
      // 或
      "expression": "concat(\"https://\", http.host, \"/new\", http.request.uri.path)"  // 动态表达式
    },
    "status_code": 301,           // 301 | 302 | 307 | 308
    "preserve_query_string": true // 是否保留查询参数
  }
}
```

**表单字段**：
| 字段 | 类型 | 说明 |
|------|------|------|
| URL 类型 | Picker（静态/动态） | 静态 = `value`，动态 = `expression` |
| 目标 URL / 表达式 | TextField | 静态输入 URL；动态输入 Cloudflare 表达式 |
| 状态码 | Picker | 301（永久）/ 302（临时）/ 307（临时保留方法）/ 308（永久保留方法） |
| 保留查询参数 | Toggle | `preserve_query_string` |

**@State 变量**：
```swift
@State private var redirectURLType: RedirectURLType = .static  // enum: static, dynamic
@State private var redirectTargetURL = ""
@State private var redirectExpression = ""
@State private var redirectStatusCode = 301
@State private var redirectPreserveQuery = false
```

---

#### 3.1.2 `set_config`（配置规则）

**Phase**：`http_config_settings`

**API action_parameters 结构（所有字段均可选，组合使用）**：
```json
{
  "automatic_https_rewrites": true,
  "bic": true,                         // Browser Integrity Check
  "email_obfuscation": false,
  "hotlink_protection": false,
  "rocket_loader": true,
  "opportunistic_encryption": true,
  "fonts": false,
  "disable_rum": true,
  "disable_zaraz": true,
  "security_level": "under_attack",    // "off" | "essentially_off" | "under_attack"
  "ssl": "flexible",                   // "off" | "flexible" | "full" | "strict" | "origin_pull"
  "polish": "webp",                    // "off" | "lossless" | "lossy" | "webp"
  "min_tls_version": "1.2"            // "1.0" | "1.1" | "1.2" | "1.3"
}
```

**表单设计**：使用多组 Toggle + Picker，每项有单独的"启用"开关

| 字段 | 类型 | 分组 |
|------|------|------|
| Automatic HTTPS Rewrites | Toggle | 安全 |
| Browser Integrity Check | Toggle | 安全 |
| Email Obfuscation | Toggle | 安全 |
| Hotlink Protection | Toggle | 安全 |
| Security Level | Picker (off/essentially_off/under_attack) | 安全 |
| SSL Mode | Picker (off/flexible/full/strict/origin_pull) | 加密 |
| Min TLS Version | Picker (1.0/1.1/1.2/1.3) | 加密 |
| Opportunistic Encryption | Toggle | 加密 |
| Rocket Loader | Toggle | 性能 |
| Polish (Image) | Picker (off/lossless/lossy/webp) | 性能 |
| Fonts | Toggle | 性能 |
| Disable RUM | Toggle | 其他 |
| Disable Zaraz | Toggle | 其他 |

**设计要点**：
- 每项配置前有一个"覆盖"Toggle（类似 Origin Rules 的 OriginOverrideRow 模式）
- 只有启用"覆盖"的项才会包含在 action_parameters 中
- 未启用的项不发送，保持 Cloudflare 默认值

**@State 变量**（使用 struct 封装）：
```swift
struct ConfigOverride: Identifiable {
    let id: String        // 对应 API key，如 "bic"
    let title: String
    var isOverridden: Bool = false
    var boolValue: Bool = true
    var stringValue: String = ""
}

@State private var configOverrides: [ConfigOverride] = [...]
```

---

#### 3.1.3 `set_cache_settings`（缓存规则）

**Phase**：`http_request_cache_settings`

**API action_parameters 核心结构**：
```json
{
  "cache": true,
  "edge_ttl": {
    "mode": "override_origin",        // "respect_origin" | "override_origin" | "bypass_by_default"
    "default": 86400,                 // 秒，仅 override 时有效
    "status_code_ttl": [
      { "status_code_range": { "from": 200, "to": 299 }, "value": 86400 },
      { "status_code_range": { "from": 400, "to": 499 }, "value": 0 },
      { "status_code_range": { "from": 500 },            "value": -1 }
    ]
  },
  "browser_ttl": {
    "mode": "override_origin",        // "respect_origin" | "override_origin" | "bypass_by_default"
    "default": 3600
  },
  "serve_stale": { "disable_stale_while_updating": true },
  "respect_strong_etags": true,
  "origin_error_page_passthru": true,
  "cache_key": {
    "ignore_query_strings_order": true,
    "cache_deception_armor": true
  },
  "cache_reserve": {
    "eligible": true,
    "minimum_file_size": 100000
  }
}
```

**表单字段（分层）**：

**基础设置**：
| 字段 | 类型 |
|------|------|
| 启用缓存 | Toggle (`cache`) |
| Edge TTL 模式 | Picker (respect_origin / override_origin / bypass_by_default) |
| Edge TTL 默认值（秒） | TextField（仅 override 时显示） |
| Browser TTL 模式 | Picker |
| Browser TTL 默认值（秒） | TextField（仅 override 时显示） |

**高级设置（DisclosureGroup）**：
| 字段 | 类型 |
|------|------|
| 尊重强 ETag | Toggle |
| 源站错误页面透传 | Toggle |
| 禁用过期内容更新 | Toggle |
| 忽略查询参数顺序 | Toggle |
| 缓存欺骗防护 | Toggle |
| Cache Reserve 资格 | Toggle |
| Cache Reserve 最小文件大小 | TextField |

**@State 变量**：
```swift
@State private var cacheEnabled = true
@State private var edgeTTLMode = "respect_origin"
@State private var edgeTTLDefault = ""
@State private var browserTTLMode = "respect_origin"
@State private var browserTTLDefault = ""
@State private var respectStrongEtags = false
@State private var originErrorPagePassthru = false
@State private var disableStaleWhileUpdating = false
@State private var ignoreQueryOrder = false
@State private var cacheDeceptionArmor = false
@State private var cacheReserveEligible = false
@State private var cacheReserveMinSize = ""
```

---

#### 3.1.4 `compress_response`（压缩规则）

**Phase**：`http_response_compression`

**API action_parameters 结构**：
```json
{
  "algorithms": [
    { "name": "brotli" },
    { "name": "gzip" },
    { "name": "auto" }
  ]
}
```

**可选算法**：`gzip`、`brotli`、`zstd`、`none`、`auto`、`default`

**规则**：`none`、`auto`、`default` 必须在列表末尾；若只指定具体算法且无匹配，响应不压缩。

**表单字段**：
| 字段 | 类型 | 说明 |
|------|------|------|
| 压缩算法 | 多选 Toggle 列表 | 勾选需要的算法，可排序 |
| 回退策略 | Picker (auto/none/default) | 可选的末尾 fallback |

**@State 变量**：
```swift
@State private var compressGzip = true
@State private var compressBrotli = true
@State private var compressZstd = false
@State private var compressFallback = "auto"  // "auto" | "none" | "default" | ""
```

---

#### 3.1.5 `serve_error`（自定义错误响应）

**Phase**：`http_custom_errors`

**API action_parameters 结构**：
```json
{
  "content": "<html><body><h1>Custom Error</h1></body></html>",
  "content_type": "text/html",
  "status_code": 503
}
```

**约束**：
- `status_code`：400-999
- `content_type`：`text/html` | `text/plain` | `application/json` | `text/xml`
- `content` 最大 10 KB

**表单字段**：
| 字段 | 类型 | 说明 |
|------|------|------|
| 状态码 | TextField (数字) | 400-999 |
| 内容类型 | Picker | text/html, text/plain, application/json, text/xml |
| 错误内容 | TextEditor | 多行文本编辑器，显示字符计数 |

**@State 变量**：
```swift
@State private var serveErrorStatusCode = "503"
@State private var serveErrorContentType = "text/html"
@State private var serveErrorContent = ""
```

---

### 3.2 实施步骤

#### 步骤 1：扩展 `actionOptions`（行 57-65）

为每个新 Phase 返回正确的 action 列表：

```swift
private var actionOptions: [String] {
    if phase == "http_request_origin" {
        return ["route"]
    }
    if isTransformPhase {
        return ["rewrite", "skip", "log"]
    }
    if phase == "http_request_dynamic_redirect" {
        return ["redirect"]
    }
    if phase == "http_config_settings" {
        return ["set_config"]
    }
    if phase == "http_request_cache_settings" {
        return ["set_cache_settings"]
    }
    if phase == "http_response_compression" {
        return ["compress_response"]
    }
    if phase == "http_custom_errors" {
        return ["serve_error"]
    }
    return defaultActionOptions
}
```

#### 步骤 2：新增模式检测属性（行 71-77 之后）

```swift
private var isRedirectMode: Bool {
    phase == "http_request_dynamic_redirect" && action == "redirect"
}
private var isConfigMode: Bool {
    phase == "http_config_settings" && action == "set_config"
}
private var isCacheSettingsMode: Bool {
    phase == "http_request_cache_settings" && action == "set_cache_settings"
}
private var isCompressMode: Bool {
    phase == "http_response_compression" && action == "compress_response"
}
private var isServeErrorMode: Bool {
    phase == "http_custom_errors" && action == "serve_error"
}
private var hasSpecializedForm: Bool {
    isOriginRouteMode || isTransformRewriteMode || isRedirectMode
    || isConfigMode || isCacheSettingsMode || isCompressMode || isServeErrorMode
}
```

#### 步骤 3：新增 @State 变量（行 44-46 之后）

参见上方各 Action 的 @State 定义。

#### 步骤 4：新增表单 Section（行 468 `} else {` 之前）

每个 Action 一个条件 Section，跟随 Origin Route / Transform Rewrite 的模式。示例结构：

```swift
// 在行 468 之前插入
if isRedirectMode {
    redirectFormSection        // 提取为独立 @ViewBuilder 方法
}
if isConfigMode {
    configFormSection
}
if isCacheSettingsMode {
    cacheSettingsFormSection
}
if isCompressMode {
    compressFormSection
}
if isServeErrorMode {
    serveErrorFormSection
}
```

将通用 JSON 编辑器的条件从 `} else {` 改为 `} else if !hasSpecializedForm {`。

#### 步骤 5：新增 `buildXXXActionParameters()` 构建器（行 1422 之后）

在 `buildActionParameters()` 中增加分支：

```swift
private func buildActionParameters() -> [String: RulesetJSONValue]? {
    if isOriginRouteMode { return buildOriginRouteActionParameters() }
    if isTransformRewriteMode { return buildTransformRewriteActionParameters() }
    if isRedirectMode { return buildRedirectActionParameters() }
    if isConfigMode { return buildConfigActionParameters() }
    if isCacheSettingsMode { return buildCacheSettingsActionParameters() }
    if isCompressMode { return buildCompressActionParameters() }
    if isServeErrorMode { return buildServeErrorActionParameters() }
    return parsedActionParameters
}
```

每个构建器负责将 @State 变量转换为 `[String: RulesetJSONValue]` 字典。

#### 步骤 6：新增 `populateXXXFields()` 填充方法（行 600-617 区域）

编辑已有规则时，从 `initialRule.actionParameters` 解析并填充表单字段：

```swift
// 在 onAppear 的 if-else 链中新增
else if isRedirectMode {
    populateRedirectFields(from: initialRule.actionParameters)
}
else if isConfigMode {
    populateConfigFields(from: initialRule.actionParameters)
}
// ... 每个 action 类似
```

#### 步骤 7：新增 `onChange(of: action)` 清理（行 619-625）

action 切换时清空旧的专属字段。

#### 步骤 8：新增 L10n key

每个 action 表单约需 8-15 个新 L10n key（标题、提示、Picker 选项等）。

#### 步骤 9：默认 action 初始化（行 609-617）

新建规则时自动选择该 Phase 的唯一 action：

```swift
else if phase == "http_request_dynamic_redirect" {
    action = "redirect"
    redirectStatusCode = 301
}
else if phase == "http_config_settings" {
    action = "set_config"
}
// ... 每个新 phase 类似
```

---

## 四、方向 2：规则排序（拖拽）

### 4.1 背景

Cloudflare 规则按数组顺序执行，先匹配先生效。当前 PhaseRulesListView 没有排序功能。

### 4.2 Cloudflare API 支持

**方式一：整体替换（推荐用于拖拽完成后的提交）**
```
PUT /zones/{zone_id}/rulesets/phases/{phase_name}/entrypoint
Body: { "rules": [ ... 按新顺序排列的完整规则数组 ... ] }
```

**方式二：单条规则移动（可选，轻量）**
```
PATCH /zones/{zone_id}/rulesets/{ruleset_id}/rules/{rule_id}
Body: { "position": { "index": 3 } }
// 或 { "position": { "before": "" } }  // 移到最前
// 或 { "position": { "after": "rule_id" } }  // 移到某条之后
```

**现有模型支持**：`RulesetRulePosition` 已存在（`Ruleset.swift` 行 98-102），含 `index`、`before`、`after` 字段。

**现有 API 支持**：`updatePhaseRuleset` 端点已存在（`APIEndpoint.swift`），`PhaseRulesRepository.updateAllRules()` 可用。

### 4.3 实施步骤

#### 步骤 1：PhaseRulesListViewModel 增加 reorder 方法

```swift
func moveRules(from source: IndexSet, to destination: Int) {
    rules.move(fromOffsets: source, toOffset: destination)
    hasUnsavedOrder = true
}

func saveOrder() async {
    // 调用 repository.updateAllRules() 提交重排后的完整规则数组
}
```

#### 步骤 2：PhaseRulesListView 增加 EditMode + .onMove

```swift
@State private var editMode: EditMode = .inactive

// 在 ForEach 上增加
.onMove { source, destination in
    viewModel.moveRules(from: source, to: destination)
}

// toolbar 增加
.toolbar {
    EditButton()
}
.environment(\.editMode, $editMode)
```

#### 步骤 3：增加"保存排序"按钮

当 `hasUnsavedOrder == true` 时在 toolbar 或底部显示"保存排序"按钮，调用 `saveOrder()`。

#### 步骤 4：增加 L10n key

- `rulesReorderSave`：保存排序
- `rulesReorderHint`：拖拽调整规则执行顺序

---

## 五、方向 3：规则快速开关

### 5.1 现有参考模式

**DNSRecordListView**（`Features/DNS/Views/DNSRecordListView.swift`）：
- 行 24-31：行内 tap gesture 切换代理状态
- 使用乐观更新：先更新 UI 再调 API

### 5.2 实施步骤

#### 步骤 1：PhaseRulesListViewModel 增加 toggleRule 方法

```swift
func toggleRule(_ rule: RulesetRule) async {
    // 1. 乐观更新本地 rules 数组中的 enabled 状态
    // 2. 调用 repository.updateRule()，body 只含 enabled 字段
    // 3. 失败时回滚 + 显示错误
}
```

#### 步骤 2：PhaseRulesListView 的 PhaseRuleRowView 增加 Toggle

在 PhaseRuleRowView 的 HStack 中，将当前的静态 enabled 标签替换为可交互的 Toggle：

```swift
// 替换行 147-155 的 if-else
Toggle("", isOn: Binding(
    get: { rule.enabled },
    set: { _ in
        Task { await viewModel.toggleRule(rule) }
    }
))
.labelsHidden()
```

#### 步骤 3：增加触觉反馈

切换成功时触发 `UIImpactFeedbackGenerator(.light)`（项目已有 haptics 使用模式）。

---

## 六、方向 4：搜索与筛选

### 6.1 现有参考模式

- `DNSRecordListView`：`.searchable(text:placement:prompt:)` 行 66
- `RuleEditView`：`.searchable` 行 1914
- `ZoneListView`：`.searchable` 行 40

### 6.2 实施步骤

#### 步骤 1：PhaseRulesListViewModel 增加筛选逻辑

```swift
var searchText = ""

var filteredRules: [RulesetRule] {
    guard !searchText.isEmpty else { return rules }
    let query = searchText.lowercased()
    return rules.filter {
        $0.expression.lowercased().contains(query)
        || $0.action.lowercased().contains(query)
        || ($0.description?.lowercased().contains(query) ?? false)
    }
}
```

#### 步骤 2：PhaseRulesListView 增加 .searchable

```swift
.searchable(
    text: $viewModel.searchText,
    placement: .navigationBarDrawer(displayMode: .automatic),
    prompt: L10n.rulesSearchPrompt
)
```

#### 步骤 3：ForEach 数据源改为 filteredRules

```swift
ForEach(viewModel.filteredRules) { rule in ... }
```

#### 步骤 4：增加 L10n key

- `rulesSearchPrompt`：搜索规则...

---

## 七、方向 5：清理废弃代码

### 7.1 废弃 L10n Key（共 17 个）

以下 key 经全库搜索确认无任何引用：

```
zoneFirewallTitle
zoneFirewallDesc
zoneRulesetsTitle
zoneRulesetsDesc
zonePageRulesDesc
firewallTitle
firewallNoDescription
firewallPriority
firewallPaused
firewallRunning
firewallEmpty
firewallEmptyHint
firewallA11y
rulesetsExecutionOrderFirewallCustomHint
rulesetsCreateMenuFirewall
rulesetsCreateTemplateFirewallHint
rulesetsPresetNameFirewall
```

**注意**：以下 key 仍在使用，不要删除：
- `rulesPhaseFirewallCustom` — `RulesetPhase.swift` 引用
- `rulesPhaseFirewallCustomHint` — `RulesetPhase.swift` 引用
- `pageRulesTitle` — `RulesOverviewView.swift` 引用

### 7.2 废弃 API 端点（共 2 个）

以下端点在 `APIEndpoint.swift` 中定义但无任何调用方：

```swift
case getRuleset(zoneId: String, rulesetId: String)
case updateRuleset(zoneId: String, rulesetId: String)
```

可安全删除对应的 `case`、`path`、`method`、`body` switch 分支。

### 7.3 保留项

| 项目 | 原因 |
|------|------|
| `FirewallRule.swift` | `TokenPermissionRepository.swift` 仍引用 |
| `.listFirewallRules` 端点 | `TokenPermissionRepository.swift` 仍引用 |
| `.listRulesets` 端点 | `RulesOverviewViewModel.swift` 仍引用 |

### 7.4 实施步骤

#### 步骤 1：删除 17 个废弃 L10n key

从 `L10n.swift` 中移除上述 17 个 `static var` 声明。

#### 步骤 2：删除 2 个废弃 API 端点

从 `APIEndpoint.swift` 中移除 `getRuleset` 和 `updateRuleset` 的所有相关代码。

#### 步骤 3：构建验证

```bash
xcodebuild -project SteveCFDNS.xcodeproj -scheme SteveCFDNS \
  -destination "generic/platform=iOS Simulator" -configuration Debug build
```

---

## 八、实施顺序与依赖关系

```
阶段 A（独立，可并行）
├── 方向 5：清理废弃代码 ────────────── 30 分钟
└── 方向 3：规则快速开关 ────────────── 30 分钟

阶段 B（依赖阶段 A 的方向 3 完成）
├── 方向 2：规则排序（拖拽） ─────────── 45 分钟
└── 方向 4：搜索与筛选 ────────────── 30 分钟

阶段 C（最大工作量，独立于 A/B）
└── 方向 1：RuleEditView 新 Action 表单
    ├── 1a. redirect 表单 ─────────── 60 分钟
    ├── 1b. serve_error 表单 ──────── 30 分钟（最简单）
    ├── 1c. compress_response 表单 ── 30 分钟
    ├── 1d. set_config 表单 ────────── 60 分钟（字段多）
    └── 1e. set_cache_settings 表单 ─ 90 分钟（最复杂，嵌套结构）
```

### 建议实施顺序

| 序号 | 任务 | 说明 |
|------|------|------|
| 1 | 方向 5 清理 | 低风险，清理噪音 |
| 2 | 方向 3 快速开关 | 用户体验提升大，改动小 |
| 3 | 方向 4 搜索筛选 | 搜索是基础功能 |
| 4 | 方向 2 拖拽排序 | 排序对规则管理很重要 |
| 5 | 方向 1a redirect | 最常用的新 action |
| 6 | 方向 1b serve_error | 结构简单，快速交付 |
| 7 | 方向 1c compress | 结构简单 |
| 8 | 方向 1d set_config | 字段多但结构扁平 |
| 9 | 方向 1e set_cache | 最复杂，放最后 |

每步完成后构建验证，确认 BUILD SUCCEEDED 再继续下一步。
