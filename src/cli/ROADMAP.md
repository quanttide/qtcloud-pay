# ROADMAP — qtcloud-pay-cli

量潮支付账本核心命令行工作台（Rust，命令 `qtcloud-pay`）：账户 / 充值 / 券 / 代金券 / 订单 / 对账的命令行封装。当前版本线 `0.1.0`（未发布），**全部待办归 `0.1.0`**。

目标版本：`cli/v0.1.0`（首次发布，预发布可先发 `cli/v0.1.0-alpha.1`），与 provider `0.1.0` 同版验收。

服务身份依赖：qtcloud-auth `0.1.5` 提供的服务账号与 `client_credentials`，以及用户登录 JWT；pay 侧不再接受静态 `SERVICE_TOKEN` / `X-Service-Token`。

## [0.1.0] — 客户端接入（已交付 `cli/v0.1.0-alpha.1`）

### Added

- [x] 认证接入：
  - [x] 请求统一携带 `Authorization: Bearer <token>`；支持用户 JWT（`--token` 或环境变量）与 qtcloud-auth 服务账号（`QTCLOUD_AUTH_CLIENT_ID` / `QTCLOUD_AUTH_CLIENT_SECRET`，以 `client_credentials` 换取并缓存 / 刷新短期服务 JWT）
  - [x] 401 自动刷新 / 重试一次；403 提示权限不足；不再发送 `X-Service-Token`，不读取静态 `SERVICE_TOKEN`
  - [x] 管理员运维：仅在显式配置 `QTCLOUD_PAY_ADMIN_TOKEN` 时发送 `X-Admin-Token`，不写入输出与日志
- [x] 服务端地址统一：支持 `QTCLOUD_PAY_API_BASE`（优先级 `--server` > `QTCLOUD_PAY_API_BASE` > 兼容 `QTPAY_SERVER_URL` / `~/.config/qtcloud-pay/config.toml` > 默认值），同步 README、AGENTS 与配置示例
- [x] 命令对齐 provider `0.1.0` 契约：
  - [x] 账户：按 `customer_id` 幂等查建（`POST /customers/{customer_id}/account`）与查询；交易流水支持 `limit` / `offset`
  - [x] 渠道：支付（`POST /pay`）、支付状态查询（`GET /query/{order_id}`）、退款（`POST /refund`）
  - [x] 对账：一致性检查（`GET /reconcile/consistency`）与既有银行流水比对
  - [x] 订单 / 优惠券 / 代金券 / 充值既有命令按 provider 当前请求与响应契约核对，补齐缺失字段与幂等键参数
- [x] 输出与错误：统一 `--json` / `--quiet` 与退出码（0 成功 / 1 业务错误 / 2 用法错误 / 3 网络与服务端错误）；区分 422 余额不足、409 幂等冲突与服务端错误

### Tests / Docs

- [x] 测试：mock 服务端覆盖用户 token、`client_credentials` 换取与刷新、401 重试、幂等键、错误映射与 token 脱敏
- [x] 更新 `--help`、README、AGENTS 与 CHANGELOG

### Added（课堂消费与实践领券，规划中）

- [x] 商品与定价：新增 `products list|get|put` 命令，`orders create` 支持 `--product-id` 并可省略金额，由服务端取价
- [x] 代金券发放元数据：`vouchers issue` 支持 `--channel` / `--bonus-type` / `--source-ref` / `--note`，沿用 `--batch-no` 幂等
- [ ] 实践发券脚本样例：按交付单批量发券的 `--json` 用法与验收说明（批次号规范与 qtclass provider 一致）
