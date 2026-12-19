# CHANGELOG

## [0.1.0-alpha.19] - 2026-12-19

### Added

- 商品目录：新增 `Product`（id / name / scope / amount / active）与 `GET /products`、`GET /products/{id}`、`PUT /products/{id}`；`provider` 角色可读商品目录
- 订单服务端定价：`POST /orders` 携带 `product_id` 时按商品目录取价，客户端金额可省略；传入金额与商品价不一致返回 400；兼容未登记商品的历史调用
- 代金券发放元数据：`POST /accounts/{id}/vouchers` 增加 `channel` / `bonus_type` / `source_ref` 可选字段并在查询响应返回，支持实践交付发券的来源与奖励类型记录

## [0.1.0-alpha.18] - 2026-12-19

### Removed

- 下线 `SERVICE_TOKEN` 静态服务凭据与 `X-Service-Token` 通道：删除 `SERVICE_TOKEN` 配置、常量时间匹配分支及 Terraform / 工作流 secret

### Added

- 接入 qtcloud-auth 服务账号 token：校验 RS256 签名、`iss`（`AUTH_JWT_SERVICE_ISSUER`，默认 `https://api.quanttide.com/qtcloud-auth`）、`aud`（`AUTH_JWT_SERVICE_AUDIENCE`，默认 `qtcloud-pay`）、`exp` 与 `scope`；带 `scope=pay:provider` 的 token 映射 `provider` 角色
- 用户 token 与服务 token 分离校验：用户 token 仍按 `AUTH_JWT_ISSUER` / `AUTH_JWT_AUDIENCE`（默认空）校验，服务 token 使用独立配置，互不影响

### Changed

- Terraform 与 GitHub Actions 移除 `service_token` 注入，新增 `auth_jwt_service_issuer` / `auth_jwt_service_audience` 变量并注入 FC；同步 README、`docs/security.md` 与 ROADMAP

## [0.1.0-alpha.17] - 2026-12-19

### Added

- `POST /customers/{customer_id}/account`：按 `customer_id` 幂等查建账户（已存在 `200` / 新建 `201`），供 qtclass 等接入方按身份 `sub` 初始化钱包；`account.customer_id` 增加唯一索引，并发创建不产生重复账户。
- `SERVICE_TOKEN` 静态服务凭据与 `provider` 角色：服务方以 `X-Service-Token` 或 `Authorization: Bearer` 调用，获得账户查建/只读、订单读写、发券、渠道支付/查询、对账只读权限；`X-Admin-Token` 仍为管理通道，fail-closed。

### Changed

- 权限中间件支持 `SERVICE_TOKEN` 常量时间匹配；`provider` 角色权限初始化到默认角色矩阵。
- 支付渠道 API（`/pay`、`/query/{order_id}`、`/refund`）JSON 字段统一为 snake_case（`order_id` / `amount` / `subject` / `notify_url` / `return_url` / `metadata` 等），对齐接入契约。

## [0.1.0-alpha.16] - 2026-12-14

### 变更

- 健康检查路径统一为 `GET /healthz`（原 `/health`）。

## [0.1.0-alpha.15] - 2026-09-22

### Added
- 新增 `internal/transfer` 代金券转赠模块：支持创建转赠购买流水、运营审核、审核通过后向受赠账户再发行代金券，并保留 `source_transaction_id` / `issued_voucher_id` 审计链。
- 新增转赠 API：`POST /transfers`、`GET /transfers`、`GET /transfers/{id}`、`POST /transfers/{id}/review`，使用 `transfer:write` / `transfer:read` / `transfer:review` 权限。
- `/reconcile/consistency` 增加转赠链路校验，覆盖购买流水、审核状态和再发行代金券一致性。
- 新增拒绝转赠人工退款留痕：`POST /transfers/{id}/refund` 对 rejected 转赠加回购买人余额、写入退款留痕流水并关联 `refund_transaction_id`，权限为 `transfer:refund`。

### Changed
- `voucher.Service` 增加事务内发券能力 `IssueWithDB`，供转赠审核复用现有发券幂等与账本记录，不改变既有发券 API 行为。
- 属主读扩展到转赠记录：转赠双方可读取自己的转赠详情；按 `account_id` 过滤列表时账户属主可读取。
- 转赠对账扩展拒绝退款链路：rejected 未退款视为正常待处理；已关联退款时校验退款流水存在且账户、金额、类型一致。

## [0.1.0-alpha.14] - 2026-09-14

### Added
- 新增 `internal/security`：应用级 `SECRET_KEY` 强启动校验、HS256 服务端短期凭据、qtcloud-auth RS256 JWT 公钥校验、角色/权限/用户角色表和 fail-closed 权限中间件。
- 新增权限管理 API：查询角色权限、分配用户角色、签发短期服务端凭据；默认角色为 `admin` / `operator` / `viewer`。

### Changed
- `internal/security` 的 JWT/JWK/服务间凭据实现迁移为依赖 `quanttide-auth-toolkit/packages/go`，保留现有 `AUTH_JWT_PUBLIC_JWK` / `AUTH_JWT_PUBLIC_PEM` / `SECRET_KEY` 配置与 401/403 语义。
- auth JWT 验签通过后支持钱包属主读校验：`sub == customer_id` 时可读取自己的账户、流水、账单、券列表；他人数据仍 403，写端点仍需角色权限或 `X-Admin-Token`。
- `cmd/server` 生产入口改走 `app.BuildHandler`，除 `/health` 外的账本、渠道、对账、规则和权限管理端点均需认证授权；匿名 401，已认证无权 403，`X-Admin-Token` 作为系统级超管通道保留。
- Terraform 与 GitHub Actions 增加 `SECRET_KEY`、`AUTH_JWT_PUBLIC_JWK`、`AUTH_JWT_ISSUER`、`AUTH_JWT_AUDIENCE` 注入。

### Fixed
- 权限管理 API 改为在 `BuildHandler` 中使用真实 `SECRET_KEY` verifier 注册，避免服务端短期凭据使用测试密钥签发。

## [0.1.0-alpha.10] - 2026-09-02

### Added
- 代金券计价规则集校验支持追加奖励：`bonus_type` 承载首次完成、产出评定、群内互动，`amount_rule` 承载动态等额或 100/500 元评定制金额规则。

### Changed
- `qtclass-voucher-pricing` 测试夹具同步支付工程档案最新版本，发行渠道由 4 个扩展为 7 个；规则快照仍只用于录入与查询，不改变发券/结算执行路径。

## [0.1.0-alpha.9] - 2026-09-02

### Added
- 新增实训基地代金券计价规则集 `voucher.PricingRuleSet`：支持通过管理 API 幂等录入/查询/更新发行渠道、核销定价和 `billing_semantics`，保留一对一咨询职级档位与超额申请流程配额维度。

### Changed
- `app.Open` AutoMigrate 增加规则集表；`voucher` 管理 API 使用现有 `ADMIN_TOKEN` / `X-Admin-Token` fail-closed 保护，不改变发券与订单结算既有行为。

### Fixed
- 新增 `GET /health` 只读健康检查，补齐 FC 部署验收与监控探活入口。

## [0.1.0-alpha.5] - 2026-08-03

### Fixed
- ACR 幂等创建步骤修复：换 `setup-aliyun-cli-action` 注入凭证（原 `aliyun-cli-action` 凭证输入无效）、改用实例版 API（`ListInstance` 取个人版实例 ID + `--InstanceId` 参数）、去掉错误吞没（`Get` 查存在才创建，失败即 fail）——此前命名空间/仓库从未创建成功，push 报 `insufficient_scope`

### Changed
- 新增 CI 维护指南 `docs/dev-guide/ci.md`：凭证体系、踩坑记录、调试方法与维护清单（iac.md 互链）

## [0.1.0-alpha.4] - 2026-08-03

### Added
- 镜像双通道发布（Docker Hub + ACR）：FC 中国区无法拉取 Docker Hub 镜像（registry not reachable），部署镜像改用同地域 ACR 公开仓库直拉；CI 幂等创建 ACR 命名空间/仓库，登录使用 org secrets 固定凭证（`ALIYUN_ACR_USERNAME` / `ALIYUN_ACR_PASSWORD` / `ALIYUN_ACR_REGISTRY`）
- 新增 `docker-compose.yml`：本地一键构建并启动账本核心服务（SQLite 挂载 `./data` 持久化），Makefile 增加 `docker-up` / `docker-down`

### Changed
- 系统级资源（VPC/交换机/安全组/RDS 实例）移交 quanttide-platform 仓库管理：qtcloud-pay 改为引用远端状态（`platform.tf`），本地 IaC 仅保留数据库/账号与 FC；FC 3.0 补必填 `disk_size`
- SQLite 默认库名统一为 `qtcloud-pay.db`（app 默认 DSN / 容器 / Makefile / 文档）

### Fixed
- RDS Serverless 重建为 PostgreSQL 18：计费方式必须为 `Serverless`（Postpaid 非法）、可用区 cn-hangzhou-k（B 区无库存）、升级预检查确认 17→18 合法（官方文档过时）

## [0.1.0-alpha.3] - 2026-08-03

### Fixed
- RDS 服务关联角色修正：正确名称 `AliyunServiceRoleForRdsPgsqlOnEcs`（rds 产品 API），已创建并改为文档化一次性前置（不再由 terraform 管理，见 docs/dev-guide/iac.md）

### Changed
- 移除 workflow_dispatch 手动触发：部署仅由 `provider/*` tag 驱动（生产保护）

## [0.1.0-alpha.2] - 2026-08-03

### Changed
- 部署选型落地：环境默认 `prod`，数据库账号 `qtcloud_pay`；VPC/RDS 归入系统级 `quanttide` 命名与资源组（命名规则见 docs/dev-guide/iac.md）
- Docker 镜像改名 `qtcloud-pay-provider`（本地 Makefile 标签同步，为 cli/studio 镜像预留命名空间）
- 生产保护：RDS/VPC `prevent_destroy` + RDS 删除保护、OSS 状态桶版本控制、deploy 挂 `production` 环境（可配 Required reviewers）

### Fixed
- CI 部署链路：阿里云凭证 secret 改用 `ALIYUN_ACCESS_KEY_ID` / `ALIYUN_ACCESS_KEY_SECRET`；镜像名改经 `GITHUB_ENV` 传递（job output 含 secret 会被 GitHub 脱敏置空）
- 创建 RDS PostgreSQL 服务关联角色（`AliyunServiceRoleForRdsPgsqlOnEcs`，rds 产品 API），解决首次开通 `ServiceLinkedRole.NotExist`

## [0.1.0-alpha.1] - 2026-08-03

### Added
- 新增 `cmd/server` 入口：从环境变量加载配置、组装依赖、启动服务，支持优雅关闭
- 新增 `internal/middleware` 请求日志中间件（方法、路径、状态码、耗时）
- 新增 `Makefile`（build/run/test/vet/lint/clean）
- **实现账本核心（服务端 v0.1.0，M1–M4）**：
  - `internal/account`：账户与余额，充值登记（打款凭证号幂等）
  - `internal/transaction`：交易账本，账本写入唯一入口（幂等键 + 唯一约束），流水查询
  - `internal/coupon` / `internal/voucher`：优惠券（折扣/满减）与代金券批量发放（批次号幂等）、过期惰性流转、结算核销/抵现
  - `internal/billing`：计费规则，默认抵扣顺序「满减 → 折扣 → 代金券 → 余额」（纯计算）
  - `internal/order`：订单与结算，单事务编排（锁账户串行化、消费/核销交易、结算明细快照）
  - `internal/reconciliation`：对账与可查（余额-交易一致性校验、银行流水 CSV 核对、账单导出）
- 存储：GORM 统一调度，开发 SQLite / 生产 PostgreSQL 方言切换；AutoMigrate 建表
- 账本核心单元测试覆盖各包 95% 以上（多数 100%）

### Changed
- 按标准 Go 项目布局重构结构：`internal/` 私有代码分层，`channel` 渠道模块（transport/service/adapters/model），`wechat`/`alipay` 移入 `internal/channel/`（不再可外部导入）
- 配置由构造时传参改为环境变量注入（`WECHAT_*` / `ALIPAY_*`，存储用 `DB_DRIVER` / `DATABASE_URL` / `DB_SQLITE_DSN`）
- 更新 README：使用方式由库引用改为服务运行（环境变量 + HTTP API），补充账本核心 API
- 抽取 `internal/app` 组装包（`Open` / `OpenDB` / `BuildMux` / `NewProvider`），生产入口与测试共用
- Python 端到端测试：编译真实二进制 + 临时 SQLite 库启动服务，`tests/` 下覆盖 tests.md 全部 25 个 TC（含并发幂等、过期状态机、三业务总对账）

### Fixed
- 修复核销交易幂等键冲突：优惠券与代金券自增 ID 各自从 1 开始，幂等键加入抵扣类型区分（`settle:{order}:redeem:{kind}:{id}`）
- 修复发券交易幂等键跨类型冲突：优惠券与代金券可能使用相同批次号，幂等键按类型命名空间（`issue:coupon:{batch}` / `issue:voucher:{batch}`）
- 修复折扣券语义：rate 为折扣力度（9 折 = rate 90 = 省 10%），抵扣 = 应付 × (100 − rate) / 100；多张折扣券选力度最大（rate 最低）
- 修复 SQLite 并发写锁：`app.Open` 对非 PostgreSQL 驱动限制连接池为单连接（`SetMaxOpenConns(1)`），消除文件库并发结算 `database is locked` → 500（Go `:memory:` 测试因自设单连接未暴露，Python 端到端并发用例才复现）

### Changed
- **金额传输改为元（两位小数数字）**：新增 `pkg/money.Cents`（JSON 元 ↔ 内部分，严格校验拒绝三位及以上小数）；transport 请求/响应金额字段统一经 `Cents` 转换，内部账本仍为整数分（service/repository 零改动）；`POST /reconcile/bank` CSV 保持分（`amount_cents`）；文档与三层测试（单测/itest/端到端）同步更新
- 新增 Docker 部署：多阶段 `Dockerfile`（golang:1.26-alpine 构建含 SQLite CGO 工具链 → alpine:3.20 非 root 运行）+ `.dockerignore` + Makefile `docker-build`/`docker-run`
- **billing 纯计算提炼至标准库**：`pkg/billing`（`Calculate`/`Deduction`/`CouponInput`/`VoucherInput`/错误契约）；本模块改类型别名 + 转发，`BillingRule` 规则表（gorm）留服务端，`order` 调用方零改动
- **transport 公共件提炼至标准库 `pkg/httpapi`**：`writeJSON`/`writeError`/`writeServiceError`/`parsePagination` 在 6 个模块的重复实现收敛为统一响应、错误映射（各模块注册 `errMapper`）与分页；错误体与状态码映射规则唯一化
- **中间件提炼至标准库 `pkg/middleware`**：请求日志中间件迁出，`internal/middleware` 删除
- **券/订单状态提炼至标准库 `pkg/status`**：`CouponStatus`（issued/used/expired）、`OrderStatus`（created/settled）契约化，本地常量改引用

## [0.0.1] - 2026-07-11

### Added
- 初始化项目配置和支付 API HTTP 服务  
- 实现微信 JSAPI 和支付宝页面支付提供者  
- 新增 Provider 接口及 Go 模块  
- 添加 API 参考、开发者指南、用户指南等文档  
- 新增 WrongMethod/InvalidBody API 测试，提升 wechat/alipay 包测试覆盖率至 95% 以上  

### Changed
- 更新 README，补充实现细节并简化范围，添加 ROADMAP 文档  

### Fixed
- 修复 SetTransport 未委托给 gopay http 客户端的问题，同时修正 provider_test 中的 mock 代码
