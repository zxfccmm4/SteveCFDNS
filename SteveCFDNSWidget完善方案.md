# SteveCFDNSWidget 完善方案（已落地）

## 1. 目标与范围
本次完善聚焦以下目标：
- 支持 Widget 按 Zone 独立配置（每个组件实例可选不同 Zone）
- 修复 Widget 数据口径和同步链路问题，避免与 Analytics 页面范围耦合
- 增强多账户场景下的 Widget 数据刷新能力（保守实时：每账号最短 30 分钟）
- 新增第三个组件：`systemLarge` 的 24h 流量四指标 Widget

## 2. 已完成的核心改造

### 2.1 数据契约升级到 V2（App Group）
文件：`SteveCFDNS/Core/Widget/WidgetDataSync.swift`

新增 V2 模型与键：
- `WidgetZoneCatalogItem`
- `WidgetZoneStatusSnapshot`
- `WidgetTrafficSnapshotV2`
- `widget.zone.catalog.v2`
- `widget.zone.status.byZone.v2`
- `widget.traffic.byZone.v2`
- `widget.configured.zones.v2`
- `widget.sync.lastRefreshByAccount.v2`

新增能力：
- `syncZoneCatalog(accountId:accountLabel:zones:)`
- `syncZoneStatus(accountId:zones:)`
- `syncTraffic(zoneId:summary:)`
- `loadConfiguredZoneIDs()`
- `touchConfiguredZone(zoneId:at:)`
- `shouldRefresh(accountId:minInterval:)`
- `touchRefreshTimestamp(accountId:at:)`
- `clearAccountData(accountId:)`
- `clearAllWidgetSnapshots()`

兼容策略：
- 保留旧键兼容读取（wrapper 仍存在）
- 新链路默认写入 V2

### 2.2 Zone 同步从“首个 Zone”改为“全量 Zone”
文件：`SteveCFDNS/Repositories/ZoneRepository.swift`

改动点：
- 在网络成功、缓存命中、陈旧缓存回退三条路径都触发 `syncWidgetZoneData()`
- 同步内容包含 catalog + status（按账户范围）

### 2.3 解耦 Analytics 页面与 Widget 同步副作用
文件：`SteveCFDNS/Repositories/AnalyticsRepository.swift`

改动点：
- `fetchSummary(rangeDays:)` 变为纯查询，不再写 Widget
- 新增 `fetchWidgetSummary24h()` 专供 Widget 使用

### 2.4 多账户保守实时刷新协调器
文件：`SteveCFDNS/Core/Widget/WidgetRefreshCoordinator.swift`

实现策略：
- 遍历所有账户 token，按账号刷新
- 默认最小刷新间隔 30 分钟（可 force）
- 每账号先同步 Zone catalog/status
- 仅对“已被 Widget 配置使用”的 Zone 拉取 24h 流量
- 支持注入 `zoneLoader` 与 `trafficLoader`，可测试

### 2.5 主界面触发刷新接入
文件：`SteveCFDNS/Features/Common/MainTabView.swift`

触发时机：
- 首次进入主界面
- 切换账号后
- App 回到前台（`scenePhase == .active`）

### 2.6 账号删除/登出清理 Widget 数据
文件：`SteveCFDNS/Core/Auth/AuthManager.swift`

改动点：
- 删除账户时调用 `WidgetDataSync.clearAccountData(accountId:)`
- 登出时调用 `WidgetDataSync.clearAllWidgetSnapshots()`

## 3. Widget 端完善

### 3.1 SharedStore 支持 V2 + 兼容旧键
文件：`SteveCFDNSWidget/WidgetSharedStore.swift`

新增能力：
- `loadZoneCatalog()`
- `loadZoneStatus(zoneId:)`
- `loadTrafficSnapshot(zoneId:)`
- `loadConfiguredZoneIDs()`
- `touchConfiguredZone(zoneId:at:)`

### 3.2 Zone 配置 AppIntent
文件：`SteveCFDNSWidget/WidgetZoneIntent.swift`

新增：
- `SelectZoneIntent`（WidgetConfigurationIntent）
- `WidgetZoneEntity`（AppEntity）
- `WidgetZoneQuery`（EntityStringQuery）

### 3.3 ZoneStatusWidget 升级
文件：`SteveCFDNSWidget/ZoneStatusWidget.swift`

改动点：
- `StaticConfiguration` -> `AppIntentConfiguration`
- 支持未配置 / Zone 不可用 / 数据过期状态
- timeline 保持 15 分钟

### 3.4 TrafficOverviewWidget 升级
文件：`SteveCFDNSWidget/TrafficOverviewWidget.swift`

改动点：
- `StaticConfiguration` -> `AppIntentConfiguration`
- 支持未配置 / 无数据 / 数据过期状态
- timeline 保持 30 分钟

### 3.5 新增第三组件（systemLarge）
文件：`SteveCFDNSWidget/TrafficMetricsWidget.swift`

能力：
- 显示 24h 四指标：Requests / PageViews / Visitors / Bandwidth
- 支持 Zone 配置
- 支持无配置/无数据/过期态
- timeline 30 分钟

### 3.6 WidgetBundle 注册第三组件
文件：`SteveCFDNSWidget/SteveCFDNSWidgetBundle.swift`

## 4. 测试与验证

### 4.1 新增测试
- `SteveCFDNSTests/WidgetDataSyncTests.swift`
  - 验证 V2 catalog/status 写入
  - 验证账号级清理只清目标账户数据
  - 验证 configured zone 与 refresh timestamp 工具方法

- `SteveCFDNSTests/WidgetRefreshCoordinatorTests.swift`
  - 验证仅刷新已配置 Zone 的流量
  - 验证最小刷新间隔与 force 行为

### 4.2 本地构建结果
已通过：
- `xcodebuild -scheme SteveCFDNSWidget -destination 'generic/platform=iOS Simulator' build`
- `xcodebuild -scheme SteveCFDNS -destination 'generic/platform=iOS Simulator' build-for-testing`

## 5. 建议的手工验收清单
1. 在桌面添加两个 `ZoneStatusWidget`，分别配置不同 Zone，检查状态是否独立。
2. 添加 `TrafficOverviewWidget` 并更改 Zone，确认趋势数据随配置切换。
3. 添加 `TrafficMetricsWidget`（大尺寸）检查四指标与更新时间。
4. 切换账号后回到前台，确认 Widget 数据可刷新。
5. 删除某账号或登出，确认 Widget 不再显示旧账号数据。

## 6. 后续可选优化
1. 为 Widget 文案接入统一本地化资源（EN/ZH）并补翻译键。
2. 增加 Widget 深链，点击组件直接跳转对应 Zone 页面。
3. 给 `TrafficMetricsWidget` 增加带宽单位策略与趋势涨跌标识。
4. 在设置页增加“手动强制刷新 Widget 数据”按钮。

## 7. 热修复：添加小组件后不显示数据（2026-02-13）

### 7.1 现象
- 新增 Widget 后，Zone 已存在但显示 `--` / `暂无数据`
- 多账户或历史配置场景更容易出现

### 7.2 根因
1. Provider 在“未显式选择 Zone”时，直接取 catalog 首项；该 Zone 可能尚未有对应快照（尤其流量快照）。
2. 刷新协调器按“全局 configuredZoneIDs”筛选流量拉取，可能导致某个账户没有命中任何 Zone，从而该账户下 Zone 没有流量快照。

### 7.3 修复方案（已落地）
文件：`SteveCFDNSWidget/ZoneStatusWidget.swift`
- `resolveZone` 优先选择“已有状态快照”的 Zone；若没有再回退到 catalog 首项。

文件：`SteveCFDNSWidget/TrafficOverviewWidget.swift`
- `resolveZone` 优先选择“已有流量快照”的 Zone；若没有再回退到 catalog 首项。

文件：`SteveCFDNSWidget/TrafficMetricsWidget.swift`
- 同上，优先使用已有流量快照的 Zone。

文件：`SteveCFDNS/Core/Widget/WidgetRefreshCoordinator.swift`
- 将 configured zone 过滤改为“按当前账户求交集”：
  - `configuredZoneIDsForAccount = configuredZoneIDs ∩ accountZoneIDs`
  - 若交集为空，则兜底刷新该账户第一个 Zone 的流量

### 7.4 结果
- 新增 Widget 时默认更容易命中已有快照，减少“空数据”概率。
- 多账户下每个账户都能至少获得一个流量快照，避免因全局配置污染导致某账户完全无数据。
