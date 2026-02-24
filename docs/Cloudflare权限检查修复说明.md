# Cloudflare 权限检查修复说明

更新时间：2026-02-23

## 问题现象
- Token 在 Cloudflare 后台看起来已包含大部分权限。
- App 里“权限检查”仍提示大量 `Zone` 相关权限缺失。

## 本次修复内容
- 修复了 `TokenPermissionRepository` 的资源范围匹配逻辑：
  - 兼容 `com.cloudflare.api.account.zone.<zone_id>`
  - 兼容 `com.cloudflare.api.account.<account_id>.zone.<zone_id>`
  - 在合理场景下支持 account 级资源覆盖 zone 级能力判定
- 保留并增强了权限名匹配（`Edit/Write`、`Single Redirect` 等别名）。
- 将“无法读取 Token 明细”的提示统一为 `API Tokens Read/Write`。
- 修正 SSL 能力映射：
  - `ssl.read` / `ssl.write` 统一按 `Zone Settings Read/Edit` 判定（对应 `GET/PATCH /zones/{zone}/settings/ssl`）。
  - SSL 页面权限不足提示改为优先引导 `Zone - Zone Settings - Read`，并补充证书包接口可能需要 `SSL and Certificates - Read`。
- 新增 403 防误报分类：
  - 探测接口返回 `403` 时，解析 Cloudflare 错误详情并区分为：
    - `缺权限`：标记为 `denied`
    - `套餐/产品限制`：标记为 `skipped`
    - `无法确定`：给出“需结合面板确认”的提示，避免直接误导为缺权限

## 受影响文件
- `SteveCFDNS/Repositories/TokenPermissionRepository.swift`
- `SteveCFDNSTests/TokenPermissionRepositoryTests.swift`
- `SteveCFDNS/Core/Localization/L10n.swift`
- `SteveCFDNS/Resources/Localizable.xcstrings`
- `docs/API权限矩阵.md`

## 如何验证
1. 重新编译并安装 App（建议先删除旧安装）。
2. 进入 `设置 -> 权限检查`，点击“开始检测”。
3. 重点观察以下能力：
   - `Token 明细读取（静态强校验前提）`
   - `Zone 列表读取`
   - `DNS 写入能力`
   - `Widget - Zone 目录同步`
4. 若仍有异常，请记录上述能力行的状态与详情文案再继续排查。

## Cloudflare 面板命名说明
- App 中使用 `Single Redirect`，对应 Cloudflare 某些文档/旧文案里的 `Dynamic Redirect`。
- `Zone:Edit` 在本地匹配规则中会兼容 `Zone:Read` 判定，但最终仍以实际 API 探测结果为准。
