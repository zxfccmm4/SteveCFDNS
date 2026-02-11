# Cloudflare Rulesets API 使用说明

## 1. 这套 API 是什么

Cloudflare 文档里的“Rules（规则）”产品族，统一由 **Rulesets API** 来管理。你可以用它来创建、读取、更新、删除规则集（ruleset）和规则（rule）。

核心概念：
- **Ruleset（规则集）**：规则的容器，绑定到某个阶段（phase）。
- **Rule（规则）**：具体的条件与动作。
- **Phase（阶段）**：请求生命周期的挂载点，例如 `http_request_firewall_custom`。

相关入口：
- API 总览：`https://developers.cloudflare.com/api/`
- Rulesets 资源：`https://developers.cloudflare.com/api/resources/rulesets/`

## 2. 鉴权方式

使用 API Token：
- 需要权限：`Zone:Rulesets` 或 `Account:Rulesets`，按你的范围选择。
- 通过 `Authorization: Bearer <token>` 传递。

```bash
curl -H "Authorization: Bearer $CF_API_TOKEN" \
  https://api.cloudflare.com/client/v4/user/tokens/verify
```

## 3. 基本资源结构

### 3.1 Zone 级规则集

- 列出规则集：
  `GET /zones/{zone_id}/rulesets`
- 创建规则集：
  `POST /zones/{zone_id}/rulesets`
- 获取规则集：
  `GET /zones/{zone_id}/rulesets/{ruleset_id}`
- 更新规则集：
  `PUT /zones/{zone_id}/rulesets/{ruleset_id}`
- 删除规则集：
  `DELETE /zones/{zone_id}/rulesets/{ruleset_id}`

### 3.2 Account 级规则集

- 列出规则集：
  `GET /accounts/{account_id}/rulesets`
- 创建规则集：
  `POST /accounts/{account_id}/rulesets`
- 获取规则集：
  `GET /accounts/{account_id}/rulesets/{ruleset_id}`
- 更新规则集：
  `PUT /accounts/{account_id}/rulesets/{ruleset_id}`
- 删除规则集：
  `DELETE /accounts/{account_id}/rulesets/{ruleset_id}`

### 3.3 Rules（规则）

规则在规则集内管理：
- 列出规则：
  `GET /zones/{zone_id}/rulesets/{ruleset_id}/rules`
- 新增规则：
  `POST /zones/{zone_id}/rulesets/{ruleset_id}/rules`
- 更新单条规则：
  `PATCH /zones/{zone_id}/rulesets/{ruleset_id}/rules/{rule_id}`
- 删除规则：
  `DELETE /zones/{zone_id}/rulesets/{ruleset_id}/rules/{rule_id}`

### 3.4 Phase 入口（Entrypoint）

Phase 入口可以理解成“某阶段的默认规则集”：
- 读取入口：
  `GET /zones/{zone_id}/rulesets/phases/{phase}/entrypoint`
- 更新入口：
  `PUT /zones/{zone_id}/rulesets/phases/{phase}/entrypoint`

常见 phase：
- `http_request_firewall_custom`
- `http_request_late_transform`
- `http_request_transform`

## 4. 快速示例

### 4.1 创建一个空的 Ruleset

```bash
curl -X POST "https://api.cloudflare.com/client/v4/zones/{zone_id}/rulesets" \
  -H "Authorization: Bearer $CF_API_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "my-custom-ruleset",
    "kind": "zone",
    "phase": "http_request_firewall_custom",
    "rules": []
  }'
```

### 4.2 添加一条阻断规则

```bash
curl -X POST "https://api.cloudflare.com/client/v4/zones/{zone_id}/rulesets/{ruleset_id}/rules" \
  -H "Authorization: Bearer $CF_API_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "action": "block",
    "expression": "(http.request.uri.path contains \"/admin\")",
    "description": "Block admin path",
    "enabled": true
  }'
```

### 4.3 更新入口规则集

```bash
curl -X PUT "https://api.cloudflare.com/client/v4/zones/{zone_id}/rulesets/phases/http_request_firewall_custom/entrypoint" \
  -H "Authorization: Bearer $CF_API_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "entrypoint-ruleset",
    "rules": [
      {
        "action": "block",
        "expression": "(ip.src in {1.2.3.4})",
        "description": "Block test IP",
        "enabled": true
      }
    ]
  }'
```

## 5. 常见返回结构

```json
{
  "success": true,
  "errors": [],
  "messages": [],
  "result": {
    "id": "<ruleset_id>",
    "name": "my-custom-ruleset",
    "kind": "zone",
    "phase": "http_request_firewall_custom",
    "rules": []
  }
}
```

## 6. 常见坑

- **权限不足**：Token 必须包含 Rulesets 权限。
- **phase 不匹配**：规则集必须绑定合法 phase。
- **规则表达式语法**：需要符合 Cloudflare Firewall Expression 语法。
- **入口规则集冲突**：同一个 phase 只能有一个 entrypoint ruleset。

## 7. 参考链接

- Rulesets API：`https://developers.cloudflare.com/api/resources/rulesets/`
- Rules 文档：`https://developers.cloudflare.com/rules/`
- Firewall Expression 语法：`https://developers.cloudflare.com/ruleset-engine/rules-language/`
