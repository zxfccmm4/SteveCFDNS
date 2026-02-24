# Rulesets 条件 UI 重设计方案

> 目标：将 RuleEditView 的 Condition 区域按 Cloudflare Dashboard 模式重构为「可视化构建器 + 高级表达式编辑器」，并从 Origin 专用扩展为全 Phase 可用。

---

## 一、背景与当前问题

当前 `RuleEditView.swift` 的 Condition 区域存在 4 个核心问题：

1. 可视化条件构建器仅在 Origin phase 可用，其他 phase 只能手写表达式。
2. `conditionRowCard` 信息密度过高（折叠/拖拽/连接词/字段/操作符/值/复制/删除挤在一个卡片内）。
3. 表达式编辑体验不一致：Origin raw 与非 Origin raw 的工具能力不统一。
4. 维护成本高：Condition 逻辑与 Origin action 表单耦合，难以复用。

---

## 二、重构目标（方向A：全面泛化）

### 2.1 功能目标

- 所有 11 个 ruleset phase 都支持可视化条件构建。
- 保留高级表达式编辑器（raw mode）作为 power user 模式。
- 支持 visual/raw 双向切换，切换时保证表达式和 UI 状态可预测。

### 2.2 体验目标

- 采用 Cloudflare Web 的「When incoming requests match」结构。
- 每个条件行遵循 `Field -> Operator -> Value` 主路径。
- 连接逻辑 `AND/OR` 从卡片内部挪到行间位置，降低视觉噪音。

### 2.3 工程目标

- 将 Condition Builder 从 Origin 业务中解耦，变成 phase-aware 通用模块。
- 在不改动 API 请求结构的前提下完成 UI 与状态重构。
- 保持已有 `save()`、`buildActionParameters()`、校验逻辑可用。

---

## 三、设计基线（对齐 Cloudflare Dashboard）

Condition 区块统一为：

1. 标题区：`When incoming requests match`
2. 输入模式切换：`Expression Builder | Expression Editor`
3. Builder 模式：多行 `Field / Operator / Value` + 行间 `AND/OR`
4. Editor 模式：monospace 文本编辑 + 语法提示 + snippet
5. 实时预览：显示最终 expression（只读）

约束：

- Builder 仅覆盖基础表达式能力（无函数、无深层嵌套括号）。
- 若 raw expression 包含 Builder 不支持的结构，切回 Builder 时给出提示并保持 raw。

---

## 四、范围与非范围

### In Scope

- `RuleEditView.swift` Condition 区域重构
- Condition 数据结构泛化
- phase 级 field/operator 配置
- visual/raw 切换策略
- 现有表达式校验接入新 Builder

### Out of Scope

- 新增 Cloudflare API 端点
- action 参数结构改动
- Rule 执行顺序与列表页重构
- 复杂 AST 级表达式解析器（本期不做）

---

## 五、详细实施计划（含构建校验点）

> 执行原则：每完成一步即构建验证，成功后勾选进入下一步。

### [x] Step 1 - 抽离通用 Condition 模型

目标：将 `OriginConditionRow/Field/Operator` 升级为通用模型。

实施：

- 新建通用类型：
  - `RuleConditionRow`
  - `RuleConditionField`
  - `RuleConditionOperator`
  - `RuleConditionJoin`
- 用 `phase` 驱动 `availableFields(for:)` 与 `availableOperators(for:field:)`
- 保留现有 Origin 字段，补齐通用 phase 常用字段（host/path/method/query/ip/country/user-agent）

验收：

- 编译通过
- 旧 Origin 逻辑可映射到新模型

构建命令：

```bash
xcodebuild -project "/Users/stevezhou/Library/Mobile Documents/com~apple~CloudDocs/Developer/SteveCFDNS/SteveCFDNS.xcodeproj" -scheme SteveCFDNS -destination "generic/platform=iOS Simulator" -configuration Debug build
```

---

### [x] Step 2 - 重建 Condition Builder UI（Cloudflare 样式）

目标：替换当前杂乱的 `conditionRowCard`。

实施：

- 新布局：
  - 行头仅保留序号与删除
  - 主体三列：Field / Operator / Value
  - `AND/OR` 作为“行间控制器”，不放进每行卡片主体
- 将复制、折叠、拖拽能力做简化：
  - 默认先保留删除 + 新增
  - 拖拽保留但降噪（减少装饰与边框状态）
- 保留 country/method 的专用值输入控件

验收：

- Builder 可新增/删除条件
- UI 结构清晰，不再出现单卡片信息过载

构建命令同上。

---

### [x] Step 3 - visual/raw 双模式统一

目标：Origin 与非 Origin 共用同一套输入模式切换。

实施：

- 将 `useCustomExpression` 从 Origin 特例改为通用状态
- 所有 phase 都显示：
  - `Expression Builder`
  - `Expression Editor`
- Origin 的 `all requests` 仍保留特例（表达式=`true`）

验收：

- 任意 phase 都可切换 visual/raw
- `activeExpression` 逻辑统一且保存正确

构建命令同上。

---

### [x] Step 4 - 表达式生成与回填策略

目标：保证 Builder/Editor 切换可预测。

实施：

- 新增通用 `generatedExpression()`
- 规则：
  - visual -> raw：始终可生成
  - raw -> visual：仅当表达式可被基础模式表示时允许
  - 不可回填时提示用户并保持 raw
- 回填策略先支持“线性表达式（and/or 串联）”

验收：

- 常见表达式可以往返切换
- 非线性表达式不会导致数据损坏

构建命令同上。

---

### [x] Step 5 - 表达式编辑器体验统一

目标：统一 `expressionEditorBlock` 和 token/snippet 工具。

实施：

- 统一所有 phase 的底部插入工具（field/operator/value/snippet/recent）
- 弱化视觉复杂度（减少重复按钮层级）
- 保留现有校验反馈（括号、引号、typo）

验收：

- 非 Origin phase 获得与 Origin 同级的编辑器辅助能力
- 校验提示稳定

构建命令同上。

---

### [x] Step 6 - 清理旧 Origin 专有 Condition 代码

目标：避免双轨逻辑并降低维护成本。

实施：

- 移除仅服务旧 Origin builder 的冗余函数/状态
- 将保留逻辑迁移到通用命名
- 保持 Origin action 参数表单完全不受影响

验收：

- 编译通过
- Origin action（route）编辑功能回归正常

构建命令同上。

---

### [x] Step 7 - 回归验证与边界测试

目标：验证 11 个 phase 的 Condition 行为一致性。

检查项：

- 每个 phase：
  - 创建规则（visual）
  - 创建规则（raw）
  - 编辑已有规则
- Origin phase：
  - custom condition
  - all requests
- 各 action 现有表单不回退（redirect/rewrite/set_config/set_cache_settings/compress_response/serve_error）

验收：

- 构建成功
- 关键路径手动验证通过

---

## 六、涉及文件

核心变更：

- `SteveCFDNS/Features/Rules/Shared/RuleEditView.swift`

可能新增（若拆分组件）：

- `SteveCFDNS/Features/Rules/Shared/ConditionBuilderView.swift`
- `SteveCFDNS/Features/Rules/Shared/ConditionBuilderModels.swift`

可能更新（文案）：

- `SteveCFDNS/Core/Localization/L10n.swift`

---

## 七、风险与规避

1. 风险：raw -> visual 解析不完整导致用户表达式丢失。
   - 规避：不可解析时禁止切回并提示，不覆盖原始 expression。

2. 风险：通用字段集合与特定 phase 能力不完全匹配。
   - 规避：先提供安全子集字段，逐步扩展而非一次性全量字段。

3. 风险：Origin 特例（all requests / route 模板）被重构影响。
   - 规避：保留 Origin 特例分支，仅替换 Condition 构建层。

---

## 八、完成标准（Definition of Done）

- 11 个 phase 均支持 visual/raw 条件编辑
- Condition UI 达到 Cloudflare 风格（Field/Operator/Value + 行间 AND/OR）
- 旧代码清理完成且无功能回退
- 每一步构建验证成功并打勾

---

## 九、建议执行顺序

1. 先落 Step 1 + Step 2（模型 + UI 骨架）
2. 再做 Step 3 + Step 4（模式切换 + 生成回填）
3. 最后 Step 5 + Step 6 + Step 7（统一体验 + 清理 + 回归）
