# provider ROADMAP

按版本组织，只列直接需要落实到代码的事项。权威路线图见[域级路线图](../../../../../../data/roadmap/platform/provider.md)。

当前版本线：`0.1.0`（已发布至 `0.1.0-alpha.18`）。**全部待办归 `0.1.0`**，不再单列 v0.2.0。
服务身份依赖：qtcloud-auth `0.1.5`（patch）提供服务账号与 `client_credentials`；本仓在 `0.1.0` 内切换服务 token 验签并下线静态 `SERVICE_TOKEN`。

## 已交付基础

- 账本核心 M1–M4：账户与账本、优惠券/代金券、订单与结算、对账与可查；按量/按次扣费 `consume` 与多退少补 `refund` 已落地。
- 安全权限：应用级 `SECRET_KEY`、服务端短期凭据、qtcloud-auth JWT 验签、角色权限与 fail-closed 中间件（0.1.0-alpha.14）。
- 支付渠道：微信 JSAPI / 支付宝网页支付 Provider 实现已有（渠道能力完善项见下）。
- qtclass 模拟链路：`internal/itest/qtclass_test.go` 已覆盖充值记额度、发券/发代金券、按学习结算扣费、幂等与回滚（A01–A09）。
- 实训基地代金券计价规则集：`PricingRuleSet` 与 `/admin/voucher-pricing-rules` 已上线（2026-09-02 补充）。

## [0.1.0] — 规划中（全部待办）

### Fixed — 缺陷修复

- [ ] **F1 验收**：网关插件实地绑定验收（应用层鉴权已完成；生产阻塞遗留验收）
- [ ] **F2** 微信金额 float64 元→分 `int(x*100)` 截断精度错误（0.29→28 分）：`internal/channel` 模型改 int64 分（对齐 `money.Cents`），删 `*100` 转换与 `parseAmount`
- [ ] **F3** 支付通知无回调路由：`ParseNotify` 已实现未挂载，支付成功无法入账：`channel.RegisterRoutes` 补 `POST /notify` + 回调验签（与 T5 联动）
- [ ] **F4** 微信退款参数错误：`TotalAmount` 填了退款金额（应原单总额）；`OutRefundNo=OrderID+"-REFUND"` 同一订单只能退一次：`internal/channel/adapters.go` Refund 修正
- [ ] **F5** 支付宝退款固定返回 SUCCESS，无退款状态查询，对账不可信：`internal/channel/alipay` 补退款查询（alipay.trade.fastpay.refund.query）
- [ ] **F6** 渠道 API 错误一律 500（参数错误应 400）；`openid` 缺失时静默传空串：`internal/channel/transport.go` 参数校验 400、openid 必填校验
- [ ] **F7** 微信证书序列号 `Text(16)` 小写且去前导零，未按微信大写十六进制规范（待联调验证，若失败须 ToUpper+补零）：`internal/channel/wechat` parseCertSerial
- [ ] **F8** DB 密码明文落 tfstate：`manifests/terraform` 环境变量改密钥管理注入 + `app.go` 配置读取

### Changed — 清理与收敛（原 P2 小项）

- [ ] `channel.Server` 死代码清理（`NewServer` / `Start` / `Close` / `Shutdown` / `SetHandler` 无人调用）
- [ ] `Logging` 增加 recover 与 request ID
- [ ] AutoMigrate 生产 schema 版本化
- [ ] 渠道下单/查询落 `order` 表（与 T5 一并设计）
- [x] 下线 `SERVICE_TOKEN` 静态服务凭据：删除 `SERVICE_TOKEN` / `X-Service-Token` 中间件分支与常量时间匹配、静态 `provider` 角色映射、Terraform/工作流 secret、README / `docs/security.md` 与相关测试
- [x] 接入 qtcloud-auth 服务账号 token：校验 RS256 签名与 `iss` / `aud` / `exp` / `scope`，由服务 token 的 scope（如 `pay:provider`）映射 `provider` 权限；复用现有 `AUTH_JWT_PUBLIC_JWK` / `AUTH_JWT_PUBLIC_PEM`，补 JWKS 轮换与 fail-closed 测试
- [x] 保持用户 token 与服务 token 隔离：现有用户 access token 的 `aud` 口径不变，避免误配 `AUTH_JWT_ISSUER` / `AUTH_JWT_AUDIENCE` 拒绝全部用户 token

### Added — 能力补齐（原 v0.2.0 计划）

- [ ] **T1** 方案下发：商品目录——新模型 `Product`（id、scope、定价）与下发/管理 API
- [ ] **T2** 方案下发：计费规则管理 API——`BillingRule` 表已有（priority/condition），补 CRUD 端点
- [ ] **T3** 方案下发：券策略参数化——`billing.Calculate` 硬编码的力度选择/抵扣顺序改为规则驱动
- [ ] **T4** 账本上报：结算报表——`reconciliation` 扩展按账期/账户的结算报表端点（回给商务云）
- [ ] **T5** 支付回调自动入账——`channel` 回调（`ParseNotify`/`VerifyNotify`）→ `transaction.Append`（type=recharge，幂等键=渠道交易号）
- [ ] 规则引擎行模型扩展：一对一咨询职级档位、超额申请流程配额若进入自动计费，扩展 `BillingRule` 行模型

### 课堂消费与实践领券（归 0.1.0，规划中）

课堂消费 = 课时/课程按次扣费（余额 + 券/代金券结算）；实践领券 = 任务交付验收通过后向学员账户发放代金券。两者复用账本核心既有能力，补下面缺口。

- [ ] 课堂消费定价权威：T1 商品目录覆盖课堂产品（课程/课时 → `Product`，`scope=course`），`POST /orders` 按 `product_id` 取服务端价目并拒绝客户端任意 `amount`（与 T1 / 「订单定价权威」联动）
- [ ] 实践交付发券契约：代金券发放 API 增加发放来源/奖励类型元数据（如 `channel` / `bonus_type` / `source_ref`，向后兼容），继续以 `batch_no` 幂等；确认服务账号 `provider` 角色 `voucher:write` 可用于按交付自动发券并补集成测试
- [ ] 课堂消费实践验收：扩展 `internal/itest/qtclass_test.go` 覆盖按课时/商品结算、幂等重放、余额不足回滚、优惠券/代金券/余额混合抵扣；验收「学一节扣一节」
- [ ] 订单列表查询：新增按账户/业务/时间分页的订单查询端点（当前只有 `GET /orders/{id}`），供课堂消费记录与 Studio 运营查账使用
- [ ] 渠道在线支付前置（按需）：若课堂消费走微信/支付宝在线支付或在线充值，F3（回调路由）+ T5（回调自动入账）+ F2/F4/F5/F6 为上线前置；余额记账模式不依赖，接入文档写明

### 客户端接入（studio / cli）

目标版本：`src/cli` `cli/v0.1.0`、`src/studio` `studio/v0.1.0`（首次发布，与 provider `0.1.0` 同版验收；可先发 `cli/v0.1.0-alpha.1` / `studio/v0.1.0-alpha.1`）。

- [ ] 客户端鉴权适配：核对用户 JWT 的 `sub` 与角色（auth claims / pay 权限表）可驱动 Studio / CLI 的运营操作（`admin` / `operator` / `viewer` 权限映射）；补齐缺失的角色映射或初始化文档；`X-Admin-Token` 保留为服务端紧急运维通道，不向 Studio / CLI 分发
- [ ] 身份隔离：Studio / CLI 只使用用户 JWT 或显式运维 token，不复用 `scope=pay:provider` 服务账号调用管理 / 运营接口；同步文档与测试
- [ ] 客户端接口核对：确认 Studio / CLI 所需账户查建与钱包、流水、券 / 代金券、订单、支付 / 查询、退款、对账端点均经 `/qtcloud-pay` 网关可达，错误码与 `Idempotency-Key` 口径写入 API 文档
- [ ] 服务端地址环境变量口径与客户端统一为 `QTCLOUD_PAY_API_BASE`，同步 README 与部署说明

### qtclass 接入

- [ ] 契约收口：补齐并冻结 qtclass 接入所需文档与验收样例（账户查建、只读钱包、订单/支付、回调、错误码、金额单位、幂等键、服务身份与服务 token）
- [x] 账户查建幂等：按 `customer_id = sub` 提供稳定的查询/创建口径（`POST /customers/{customer_id}/account`，并发创建不产生重复账户）
- [ ] 订单定价权威：`POST /orders` 按 `product_id` 从服务端商品价目取价校验，不接受客户端任意 `amount`（与 T1 联动）
- [x] 服务身份与权限：下线 `SERVICE_TOKEN` 静态凭据，改由 qtcloud-auth 服务账号 `client_credentials` 签发的短期服务 JWT 映射 `provider` 最小权限角色；`X-Admin-Token` 仅服务端使用且 fail-closed
- [ ] 服务 token 联调：qtclass provider 以 `QTCLOUD_PAY_API_BASE` + `client_credentials` 调通钱包/订单/发券与对账只读
- [ ] 课堂场景验收：扩展 `internal/itest/qtclass_test.go` 至真实渠道回调入账、属主读取、服务身份与服务 token 与对账链路

### 待定决策

- **层边界仲裁**：满减力度选择、代金券不找零归商务云策略还是支付云执行语义——决定 T3 是「配置化」还是「保持硬编码、接口透传」
- **方案契约范围**：商品目录与适用范围的关系（scope 归商品目录还是独立维度）——决定 T1 的模型设计
- **订单定价权威**：商品价目归 pay 商品目录还是在业务侧定价后传入——决定订单接口是否禁止客户端金额

### 2026-09-02 加急补充：实训基地代金券计价事实

- 已新增 `voucher.PricingRuleSet` 规则集快照与 `/admin/voucher-pricing-rules` 管理 API，用于录入 qtclass 支付工程档案中的发行渠道、核销定价和开放问题。
- 管理 API 按现有 `ADMIN_TOKEN` + `X-Admin-Token` fail-closed 保护；全账本 API 的鉴权验收（F1）仍见上。
- `BillingRule` 仍只表达抵扣顺序；一对一咨询「服务者职级档位」和超额申请「流程配额」先保存在规则集 payload，后续若进入自动计费需扩展规则引擎行模型（已列入上节）。
