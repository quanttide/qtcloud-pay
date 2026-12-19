# 安全与权限

## 分层

支付服务安全分三层：

1. API 网关 JWT 鉴权：入口层校验 qtcloud-auth 签发的 JWT。
2. 服务端应用层 SECRET_KEY：支付服务自行签发和校验服务端凭据，账号系统异常时仍 fail-closed。
3. 支付域权限表：按用户、角色、权限校验每个业务端点。

身份验签实现（JWK/PEM/JWKS 解析、RS256/HS256 校验、claims 标准化、服务间凭据签发）由 `quanttide-auth-toolkit/packages/go` 提供，接入契约见其 `docs/toolkit-contract.md`；`internal/security/token.go` 为其薄封装。HTTP 中间件、路由保护表、权限表与属主校验仍由本仓库 `internal/security` 实现。

`GET /healthz` 是公开探活端点；其他账本、渠道、对账、规则和权限管理端点均受权限中间件保护。匿名请求返回 401，已认证但无权限返回 403。`X-Admin-Token` 保留为系统级超管通道，用于紧急运维和权限初始化；生产必须通过 secret 注入，缺失时不会打开对应能力。

服务接入方（如 qtclass provider）使用 qtcloud-auth 服务账号通过 `grant_type=client_credentials` 签发的短期服务 JWT，以 `Authorization: Bearer` 调用；pay 校验 RS256 签名、`iss`（`AUTH_JWT_SERVICE_ISSUER`）、`aud`（`AUTH_JWT_SERVICE_AUDIENCE`，默认 `qtcloud-pay`）与 `exp`，并按服务 token 的 `scope=pay:provider` 映射 `provider` 角色；不再接受静态 `SERVICE_TOKEN` / `X-Service-Token`。凭据错误返回 401，权限不足返回 403。

钱包读端点额外支持属主校验：qtcloud-auth JWT 验签通过后，`sub` 与 `customer_id` 匹配时，可读取 `GET /customers/{customer_id}/account`；按账户 ID 查询的自有读端点会先查账户归属，归属者匹配时可读取账户详情、流水、账单、优惠券、代金券列表，以及按自有账户过滤的转赠列表。转赠详情支持转赠双方属主读取。属主校验只覆盖读端点，不授予充值、退款、发券、转赠创建/审核、开户、删除、规则或权限管理能力；这些写端点仍走角色/权限表，空表 fail-closed。

## 配置

| 变量 | 必填 | 用途 |
|------|------|------|
| `SECRET_KEY` | 是 | 应用级密钥；缺失时启动失败 |
| `ADMIN_TOKEN` | 否 | 系统级超管通道；为空时不能旁路权限 |
| `AUTH_JWT_PUBLIC_JWK` | 否 | qtcloud-auth 的 RS256 Public JWK/JWKS |
| `AUTH_JWT_PUBLIC_PEM` | 否 | qtcloud-auth 的 PEM 公钥，本地兼容入口 |
| `AUTH_JWT_ISSUER` | 否 | 用户 token `iss` 校验值（为空不校验） |
| `AUTH_JWT_AUDIENCE` | 否 | 用户 token `aud` 校验值（为空不校验） |
| `AUTH_JWT_SERVICE_ISSUER` | 否 | 服务 token `iss` 校验值，默认 `https://api.quanttide.com/qtcloud-auth` |
| `AUTH_JWT_SERVICE_AUDIENCE` | 否 | 服务 token `aud` 校验值，默认 `qtcloud-pay` |

当前生产接入 qtcloud-auth 时，`AUTH_JWT_ISSUER` 与 `AUTH_JWT_AUDIENCE` 必须保持为空：qtcloud-auth 当前用户 access token 无 `iss`，且 `aud` 为客户端 ID `qtcloud-auth`，误配任一值都会导致全部合法用户 token 被支付服务拒绝。服务 token 单独走 `AUTH_JWT_SERVICE_ISSUER` / `AUTH_JWT_SERVICE_AUDIENCE`，与用户 token 校验互不影响；带 `scope=pay:provider` 的 token 才按服务身份处理。

`SECRET_KEY` 必须使用强随机值并放在 GitHub 仓库级 secret；密码本单独表格记录：系统 `qtcloud-pay`、用途 `provider SECRET_KEY`、存储位置 `GitHub secret SECRET_KEY`。如执行人无密码本权限，汇报标注“待黎想登记”。

## 角色矩阵

| 角色 | 权限 |
|------|------|
| `admin` | `*:*` |
| `operator` | 账户读写、发券、转赠读写审核退款、结算、对账读写、规则读写、渠道支付/查询/退款；无删除、无权限管理 |
| `viewer` | 账户、转赠、订单、对账、规则只读，以及渠道查询 |
| `provider` | 服务接入方：账户查建/读、订单读写、发券、渠道支付/查询、对账只读 |

权限表随 `app.Open` 自动迁移并初始化默认角色。用户标识使用 qtcloud-auth JWT 的 `sub`，也兼容 `user_id` / `customer_id`；服务 token 使用 `scope=pay:provider` 映射 `provider` 角色，服务端短期凭据仍可用 `SECRET_KEY` 签发，`sub` 同样作为权限主体。账号中心钱包回归约定为 auth `sub` 等于 pay `customer_id`，开户与属主校验均按该口径处理。

## 管理 API

以下端点需要 `security:admin` 或 `X-Admin-Token`：

| 方法 | 路径 | 说明 |
|------|------|------|
| GET | `/admin/security/permissions` | 查看角色与权限清单 |
| GET | `/admin/security/users/{user_id}/roles` | 查询用户角色 |
| PUT | `/admin/security/users/{user_id}/roles` | 分配用户角色，body: `{"roles":["operator"]}` |
| POST | `/admin/security/service-tokens` | 签发短期服务端凭据，body: `{"subject":"svc_x","ttl_seconds":3600}` |

## 网关 JWT

传统版 API Gateway JWT 认证插件配置要点：

- `parameter: Authorization`、`parameterLocation: header`，支持 `Authorization: Bearer {token}`。
- 配置 qtcloud-auth 的 Public JWK/JWKS；插件用公钥校验签名，私钥只留在签发方。
- `exp` 必填且有效期小于 7 天； claims 不放敏感数据。
- 插件绑定充值、退款、发券、查账、账户、结算、规则等支付 API。
- 插件只能认证；细粒度授权由本服务 `internal/security` 完成。

官方文档列出的网关错误语义包含 JWT 缺失 400、无匹配 JWK/过期/无效 403。对外验收若要求“匿名 401”，以支付服务 FC 直连结果为准；网关侧可通过响应映射统一成 401。

## 推广边界

`internal/security` 当前保持在支付服务内，后续稳定后抽象到 `quanttide.authentication`。其他服务端套用时只需要：

1. 启动强制读取 `SECRET_KEY`。
2. 将业务 mux 包在权限中间件后。
3. 为本域定义资源-动作权限矩阵和默认角色。
4. 复用 qtcloud-auth JWT 公钥，同时保留 SECRET_KEY 服务端凭据作为兜底身份源。

资产云不再推进独立账号系统路线；按同一 SECRET_KEY + 网关鉴权 + 本域权限模型接入。
