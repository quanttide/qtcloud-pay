# ROADMAP — qtcloud-pay-studio

量潮支付工作台客户端（Flutter，桌面 Windows/macOS + Web `studio.pay.cloud.quanttide.com`）。当前页面为总览、交易、订单、交付；账本 API 客户端 `lib/services/pay_api.dart` 保留为服务端接通层，账户 / 充值 / 发券 / 订单结算 / 对账 / 参数配置 / 规则设计七个页面已于 2026-11-30 下线。

**全部待办归 `0.1.0`**；目标版本：`studio/v0.1.0`（首次发布，预发布可先发 `studio/v0.1.0-alpha.1`；`pubspec.yaml` 当前仍为 Flutter 模板值 `1.0.0+1`，实现时改为 `0.1.0`），与 provider `0.1.0` 同版验收。模块划分与页面规范以 `doc/index.md` 为准，客户端只做展示与交互，不承载账务逻辑。

## [0.1.0] — 客户端接入（已交付 `studio/v0.1.0-alpha.1`）

### Added

- [x] 登录与鉴权：接入 qtcloud-auth 用户登录（Bearer JWT），按 pay 权限表（`admin` / `operator` / `viewer`）展示与限制操作；401 回到登录态、403 明确提示权限不足
- [x] 服务端地址：由配置 / 构建注入 `QTCLOUD_PAY_API_BASE`，不硬编码地址
- [x] 账户与钱包页：按 `customer_id` 幂等查建 / 查询账户、查看余额与交易流水（分页）
- [x] 券与代金券页：按账户查询、发放优惠券 / 代金券（批次号幂等），展示发放结果
- [x] 订单与支付页：订单明细查询、支付状态查询、退款操作与结果展示
- [x] 对账页：展示 `GET /reconcile/consistency` 一致性检查结果与差异（复用 `reconcile_diff_table` 等现有组件）
- [x] 数据源接通：上述页面使用 `pay_api.dart` 调用 provider 契约，不再依赖静态契约载荷

### Security / UX

- [x] 不内嵌、不下发 `X-Admin-Token`；不调用服务账号 `client_credentials`（服务身份仅归 qtclass provider 等机器接入方）；管理 / 运营操作经用户 JWT 与 pay 权限表授权
- [x] 错误态覆盖 401 / 403 / 422 余额不足 / 幂等冲突，保留可操作的重试与提示

### Tests / Docs

- [x] 单元、组件与 API 客户端测试覆盖各页面加载、提交、权限提示与错误态
- [x] 更新 `doc/index.md`、README 与 CHANGELOG

### Added（课堂消费与实践领券，规划中）

- [x] 商品与定价页：新增「商品」页，展示/维护课堂商品与价格（PUT `/products/{id}`）
- [ ] 发券表单补齐：按 `customer_id` 查建账户、支持 `scope` / `product_id` / `note` / 发行来源与奖励类型字段，批次号幂等提示（API 已支持发行来源/奖励类型字段）
- [ ] 订单列表接实时 API：`order_list_screen.dart` 当前读取静态 ContractStore，待 provider 订单列表端点就绪后改走 `PayApi` 并支持按账户/时间筛选
- [ ] 测试与文档：覆盖发券幂等、403、订单列表实时加载与错误态
