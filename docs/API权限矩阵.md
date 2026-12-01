# SteveCFDNS API 权限矩阵（按已实现功能）

更新时间：2026-02-23

> 目标：把“功能模块 -> 实际调用 API -> 最小权限 -> 校验方式”统一为单一事实来源。

## 1. 权限检查模块采用的判定策略
- 读能力：优先使用运行态 `requestProbe` 动态探测（2xx/403/401）。
- 写能力：使用 token 明细（`/user/tokens/{id}`）做静态强校验。
- 若无法读取 token 明细（常见于缺少 `API Tokens Read/Write`）：写能力标记为 `未校验`，不直接误判为缺失。
- 资源范围匹配同时兼容 `com.cloudflare.api.account.zone.<zone_id>`、`com.cloudflare.api.account.<account_id>.zone.<zone_id>` 与 account 级资源键，避免 zone/account key 形态差异导致误判。
- 对 `403` 探测结果新增细分：根据 Cloudflare 错误详情区分“缺权限（denied）”与“套餐/产品限制（skipped）”。

## 2. 功能与权限映射

| 模块 | 功能能力 | 关键接口 | 最小权限（建议） | 校验方式 |
|---|---|---|---|---|
| 鉴权 | Token 验证 | `GET /user/tokens/verify` | 无额外权限组 | Probe |
| 鉴权 | Token 明细读取 | `GET /user/tokens/{token_id}` | `API Tokens Read`（或 `API Tokens Write`） | Token 明细 |
| 用户 | 用户资料读取 | `GET /user` | `User Details Read` | Hybrid |
| 账户 | 账户列表读取 | `GET /accounts` | `Memberships Read` | Hybrid |
| Zone | Zone 列表读取 | `GET /zones` | `Zone Read` | Hybrid |
| Zone | Zone 创建 | `POST /zones` | `Zone Write` | Token 明细 |
| DNS | DNS 记录读取 | `GET /zones/{zone}/dns_records` | `DNS Read` | Hybrid |
| DNS | DNS 记录写入/导入导出/类型变更 | `POST/PUT/PATCH/DELETE dns_records` + `POST dns_records/batch` + import/export | `DNS Write` | Token 明细 |
| Zone | 缓存清理 | `POST /zones/{zone}/purge_cache` | `Cache Purge` | Token 明细 |
| SSL | SSL 设置读取 | `GET /zones/{zone}/settings/ssl` | `Zone Settings Read` | Hybrid |
| SSL | SSL 设置写入 | `PATCH /zones/{zone}/settings/ssl` | `Zone Settings Write` | Token 明细 |
| Rules | Rulesets 总览读取 | `GET /zones/{zone}/rulesets` | phase 对应 `* Rules Read` | Hybrid |
| Rules | Phase 读取 | `GET /zones/{zone}/rulesets/phases/{phase}/entrypoint` | 对应 phase 的 `Read` 权限 | Hybrid |
| Rules | Phase 写入 | `PUT /zones/{zone}/rulesets/phases/{phase}/entrypoint` | 对应 phase 的 `Write` 权限 | Token 明细 |
| Page Rules | 列表读取 | `GET /zones/{zone}/pagerules` | `Page Rules Read`（或 `Page Rules Write`） | Hybrid |
| Page Rules | 写入 | `POST/DELETE /zones/{zone}/pagerules` | `Page Rules Write` | Token 明细 |
| Workers | 脚本读取 | `GET /accounts/{account}/workers/scripts` | `Workers Scripts Read` | Hybrid |
| Analytics | 流量读取 | `GET /zones/{zone}/analytics/dashboard`（探测） | `Analytics Read` | Hybrid |
| Shortcuts | 列出 Zone | `GET /zones` | `Zone Read` | Token 明细 |
| Shortcuts | 清理缓存 | `POST /zones/{zone}/purge_cache` | `Cache Purge` | Token 明细 |
| Shortcuts | 创建 DNS | `POST /zones/{zone}/dns_records` | `DNS Write` | Token 明细 |
| Widget | Zone 目录同步 | `GET /zones` | `Zone Read` | Token 明细 |
| Widget | 流量同步 | analytics 接口 | `Analytics Read` | Token 明细 |

## 3. Phase 权限对照

| Phase | 读取能力 ID | 写入能力 ID | 建议权限 |
|---|---|---|---|
| `http_request_origin` | `phase.origin.read` | `phase.origin.write` | `Origin Rules Read/Write` |
| `http_config_settings` | `phase.config.read` | `phase.config.write` | `Config Settings Read/Write` |
| `http_request_transform` | `phase.transform.read` | `phase.transform.write` | `Transform Rules Read/Write` |
| `http_request_late_transform` | `phase.lateTransform.read` | `phase.lateTransform.write` | `Transform Rules Read/Write` |
| `http_request_cache_settings` | `phase.cache.read` | `phase.cache.write` | `Cache Settings Read/Write` |
| `http_response_compression` | `phase.compression.read` | `phase.compression.write` | `Response Compression Read/Write` |
| `http_request_snippets` | `phase.snippets.read` | `phase.snippets.write` | `Snippets Read/Write` |
| `http_request_firewall_custom` | `phase.firewallCustom.read` | `phase.firewallCustom.write` | `Zone WAF Read/Write` |
| `http_ratelimit` | `phase.rateLimit.read` | `phase.rateLimit.write` | `Zone WAF Read/Write` |
| `http_request_redirect` | `phase.redirect.read` | `phase.redirect.write` | `Dynamic URL Redirects Read/Write` |
| `http_custom_errors` | `phase.customErrors.read` | `phase.customErrors.write` | `Custom Errors Read/Write` |

## 4. 说明
- Page Rules 为 legacy 能力，但当前项目仍已实现，继续纳入校验。
- SSL 页面内“证书包列表”接口（`/zones/{zone}/ssl/certificate_packs`）可能额外需要 `SSL and Certificates Read`，但不作为“SSL 设置读写”能力的前置权限。
- DNS 记录类型变更自 2026-06-30 起不再支持原地 `PUT`；App 统一使用 `POST /zones/{zone_id}/dns_records/batch`，在一次请求中 `deletes` 旧记录并 `posts` 新记录。该操作会生成新的记录 ID，可能有短暂 DNS 传播窗口。
- API 探测现在会同时检查 HTTP 状态与 Cloudflare `success` envelope；HTTP 200 但 `success:false` 不再被判定为“有权限”。
- Zone 列表新增“按 DNS 可管理性过滤”开关（默认关闭）：
  - 关闭：仅依赖 `Zone Read`。
  - 开启：额外用 DNS probe 过滤可管理 Zone（权限要求更严格）。

## 5. 官方参考
- https://developers.cloudflare.com/fundamentals/api/
- https://developers.cloudflare.com/fundamentals/api/reference/permissions/
- https://developers.cloudflare.com/fundamentals/api/reference/template-url/
- https://developers.cloudflare.com/api/resources/zones/methods/list/
- https://developers.cloudflare.com/api/resources/dns/subresources/records/methods/list/
- https://developers.cloudflare.com/api/resources/rulesets/subresources/phases/subresources/entrypoint/methods/get/
- https://developers.cloudflare.com/api/resources/page_rules/methods/list/
- https://developers.cloudflare.com/api/resources/dns/subresources/records/methods/batch/
- https://developers.cloudflare.com/workers/api/

## 6. Widget 不显示数据排查
- 先在 App 内执行“权限检查”，确认至少具备：
  - `Zone - Zone - Read`
  - `Zone - Analytics - Read`（流量类小组件）
- 设置页中“按 DNS 可管理性过滤 Zone”默认应关闭：
  - 关闭时，Widget 只依赖 `Zone Read` 同步 Zone 目录。
  - 开启时，会额外依赖 DNS 探测成功，可能导致 Zone 被过滤掉。
- 切换账号或权限后，建议进入 Zone 列表页手动下拉刷新一次，触发 Widget 同步缓存刷新。
