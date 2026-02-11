# Rulesets 功能实施计划（ZoneDetailView 集成）

> 目标：基于 `cloudflare-rulesets-api-guide.md`，在 `ZoneDetailView` 新增 Rulesets 管理入口，按 MVVM + 原生 SwiftUI 架构实现 Zone 级 Rulesets/Rules 管理。
> 
> 约束：不引入第三方依赖；每个步骤必须有可执行验证；完成后勾选。

---

## 0. 范围与验收标准

### 范围

- Zone 级 Rulesets：列表、创建、查看、更新、删除
- Ruleset 内 Rule：列表、创建、更新、删除
- 在 `ZoneDetailView` 管理区新增入口
- 全量本地化（简体中文 + English）
- UI 使用原生组件，风格对齐 iOS 最新 HIG

### 不在本期范围

- Account 级 Rulesets 管理
- Phase entrypoint 高级编排 UI（仅预留接口，不在首版提供复杂交互）

### 最终验收

- [x] `xcodebuild` 构建通过
- [x] 单元测试通过（至少不引入新增失败）
- [x] ZoneDetail -> Rulesets 流程可走通（增删改查）
- [x] 中英文切换下 UI 文案完整，无硬编码

---

## 1. API 模型层（Models）

### 1.1 新增文件

- [x] 创建 `SteveCFDNS/Models/API/Ruleset.swift`

### 1.2 实现内容

- [x] 定义 `Ruleset`（`Codable`, `Identifiable`, `Sendable`）
  - 字段：`id`, `name`, `description`, `kind`, `phase`, `rules`, `lastUpdated`
  - `CodingKeys` 映射：`last_updated` -> `lastUpdated`
- [x] 定义 `RulesetRule`（`Codable`, `Identifiable`, `Sendable`）
  - 字段：`id`, `action`, `expression`, `description`, `enabled`, `actionParameters`, `position`
  - `CodingKeys` 映射：`action_parameters`、`last_updated` 等 snake_case 字段
- [x] 定义请求体：
  - `RulesetCreateBody`
  - `RulesetUpdateBody`
  - `RulesetRuleCreateBody`
  - `RulesetRuleUpdateBody`
- [x] 提供最小展示辅助属性（例如 action 的展示名）

### 1.3 验证

- [x] `lsp_diagnostics`：`Ruleset.swift` 无 error
- [x] 与 `FirewallRule.swift`/`PageRule.swift` 风格一致（`nonisolated struct` + `CodingKeys`）

---

## 2. APIEndpoint 扩展

### 2.1 修改文件

- [x] 修改 `SteveCFDNS/Core/Network/APIEndpoint.swift`

### 2.2 实现内容

- [x] 新增 case（Zone 级）
  - `listRulesets(zoneId:)`
  - `createRuleset(zoneId:, body:)`
  - `getRuleset(zoneId:, rulesetId:)`
  - `updateRuleset(zoneId:, rulesetId:, body:)`
  - `deleteRuleset(zoneId:, rulesetId:)`
  - `listRulesetRules(zoneId:, rulesetId:)`
  - `createRulesetRule(zoneId:, rulesetId:, body:)`
  - `updateRulesetRule(zoneId:, rulesetId:, ruleId:, body:)`
  - `deleteRulesetRule(zoneId:, rulesetId:, ruleId:)`
- [x] 在 `path` 中补全 URL
- [x] 在 `method` 中补全 GET/POST/PUT/PATCH/DELETE
- [x] 在 `body` 中补全请求体映射

### 2.3 验证

- [x] `lsp_diagnostics`：`APIEndpoint.swift` 无 error
- [x] 逐项比对 `cloudflare-rulesets-api-guide.md` 的路径和方法完全一致

---

## 3. Repository 层

### 3.1 新增文件

- [x] 创建 `SteveCFDNS/Repositories/RulesetRepository.swift`

### 3.2 实现内容

- [x] `@Observable final class RulesetRepository`
  - 状态：`rulesets`, `selectedRulesetRules`, `isLoading`, `error`
  - 依赖：`apiClient`, `zoneId`
- [x] 方法清单：
  - `fetchRulesets()`
  - `createRuleset(_:)`
  - `updateRuleset(rulesetId:body:)`
  - `deleteRuleset(rulesetId:)`
  - `fetchRules(rulesetId:)`
  - `createRule(rulesetId:body:)`
  - `updateRule(rulesetId:ruleId:body:)`
  - `deleteRule(rulesetId:ruleId:)`
- [x] 错误处理与日志
  - 对齐现有 repository：`CancellationError` / `URLError.cancelled` 静默
  - 使用 `AppLogger` 打点

### 3.3 验证

- [x] `lsp_diagnostics`：`RulesetRepository.swift` 无 error
- [x] 运行后可拿到 rulesets 列表（真机/模拟器 + 有效 token）

---

## 4. ViewModel 层

### 4.1 新增文件

- [x] 创建 `SteveCFDNS/Features/Rulesets/ViewModels/RulesetListViewModel.swift`
- [x] 创建 `SteveCFDNS/Features/Rulesets/ViewModels/RulesetDetailViewModel.swift`

### 4.2 实现内容

- [x] `RulesetListViewModel`
  - 暴露 `rulesets`, `isLoading`, `showError`
  - 提供 `loadRulesets()`, `refresh()`, `deleteRuleset(_:)`, `clearError()`
- [x] `RulesetDetailViewModel`
  - 暴露 `rules`, `isLoading`, `showError`
  - 提供 `loadRules()`, `refresh()`, `createRule(...)`, `updateRule(...)`, `deleteRule(...)`
- [x] 成功/失败触觉反馈接入 `HapticFeedback`

### 4.3 验证

- [x] `lsp_diagnostics`：两个 ViewModel 文件无 error
- [x] 关键状态切换可观察（加载/错误/成功）

---

## 5. View 层（SwiftUI 原生）

### 5.1 新增文件

- [x] 创建 `SteveCFDNS/Features/Rulesets/Views/RulesetListView.swift`
- [x] 创建 `SteveCFDNS/Features/Rulesets/Views/RulesetDetailView.swift`
- [x] 创建 `SteveCFDNS/Features/Rulesets/Views/RuleEditView.swift`

### 5.2 实现内容

- [x] `RulesetListView`
  - 列表展示 ruleset 名称、phase、kind、规则数、更新时间
  - 下拉刷新、空状态、错误横幅
  - 支持新增（sheet）与删除（swipe actions）
- [x] `RulesetDetailView`
  - 展示单个 ruleset 的规则列表
  - 规则卡片展示：action、expression、enabled、description
  - 支持新增/编辑/删除规则
- [x] `RuleEditView`
  - 表单字段：action、expression、description、enabled
  - 使用 `Form` + `Picker` + `TextField` + `Toggle`
  - 保存前基础校验（expression 非空）

### 5.3 iOS HIG 设计要求

- [x] 使用系统组件与系统语义色，避免自定义重样式
- [x] 导航层级清晰：列表 -> 详情 -> 编辑
- [x] 空状态使用 `ContentUnavailableView`
- [x] 错误提示复用 `ErrorBannerView`
- [x] 提供 VoiceOver 可读的 `accessibilityLabel`

### 5.4 验证

- [x] `lsp_diagnostics`：三个 View 文件无 error
- [x] 模拟器手动验证 UI 流程：打开列表、进入详情、打开编辑页

---

## 6. ZoneDetailView 入口集成

### 6.1 修改文件

- [x] 修改 `SteveCFDNS/Features/Zones/Views/ZoneDetailView.swift`

### 6.2 实现内容

- [x] 在 `managementSection` 增加 `NavigationLink`
  - 目的视图：`RulesetListView(repository: RulesetRepository(...))`
  - 文案：`L10n.zoneRulesetsTitle`, `L10n.zoneRulesetsDesc`
  - 图标：例如 `line.3.horizontal.decrease.circle`

### 6.3 验证

- [x] `lsp_diagnostics`：`ZoneDetailView.swift` 无 error
- [x] 运行后 Zone 详情页出现 Rulesets 入口并可跳转

---

## 7. 国际化（L10n + xcstrings）

### 7.1 修改文件

- [x] 修改 `SteveCFDNS/Core/Localization/L10n.swift`
- [x] 修改 `SteveCFDNS/Resources/Localizable.xcstrings`

### 7.2 实现内容

- [x] 新增 rulesets 相关 key（建议前缀 `rulesets.*`）
  - 页面标题、空状态、按钮文案、字段名、错误文案、a11y 文案
  - Zone 管理入口：`zone.management.rulesets` / `zone.management.rulesets.desc`
- [x] 英文与简中双语补齐
- [x] 禁止新增硬编码用户可见字符串

### 7.3 验证

- [x] 脚本/人工检查 `L10n.swift` key 与 `Localizable.xcstrings` 一致
- [x] EN + ZH 切换后 Rulesets 页面文案正确

---

## 8. 构建与回归验证

### 8.1 执行命令

- [x] 构建
  - `xcodebuild -scheme SteveCFDNS -destination 'platform=iOS Simulator,id=3F115D59-9E97-429E-9911-ADDB27B62FA7' build`
- [x] 测试
  - `xcodebuild test -scheme SteveCFDNS -destination 'platform=iOS Simulator,id=3F115D59-9E97-429E-9911-ADDB27B62FA7'`

### 8.2 手动回归清单

> 验证证据：
> 1) 模拟器 EN/ZH 页面流程截图：`/tmp/REGRESSION_EVIDENCE/`
> 2) 真实 Cloudflare API CRUD 记录：`RULESETS_LIVE_E2E.json`

- [x] ZoneDetail -> Rulesets -> RulesetDetail -> RuleEdit 主路径通过
- [x] 新增规则后列表即时刷新
- [x] 删除规则后列表同步变化
- [x] 无权限 token 时错误提示可理解
- [x] 下拉刷新无崩溃，重复进入页面无状态错乱

---

## 9. 任务执行顺序（建议）

1. [x] Step 1 Models
2. [x] Step 2 APIEndpoint
3. [x] Step 3 Repository
4. [x] Step 4 ViewModels
5. [x] Step 5 Views
6. [x] Step 6 ZoneDetail 集成
7. [x] Step 7 国际化
8. [x] Step 8 构建与回归

---

## 10. 完成定义（DoD）

- [x] 代码符合现有仓库模式（MVVM、`@Observable`、`APIResponse`、`ErrorBannerView`）
- [x] 新增/修改文件 `lsp_diagnostics` 全绿
- [x] 构建与测试通过
- [x] 关键功能录屏/截图验证完成
- [x] 本计划文档全部勾选完成
