# Changelog

## [0.1.0-alpha.2] - 2026-12-19

### Added

- 新增 `products list|get|put` 命令组，对接服务端商品目录（课堂/数据/云服务权威定价）
- `orders create` 支持 `--product-id` 且可省略 `--amount`（由服务端按商品取价）
- `vouchers issue` 支持 `--channel` / `--bonus-type` / `--source-ref` / `--note`，用于实践交付发券来源记录

## [0.1.0-alpha.1] - 2026-12-19

- 认证接入：支持用户 JWT（`--token` / `QTCLOUD_PAY_TOKEN`）与 qtcloud-auth 服务账号（`QTCLOUD_AUTH_CLIENT_ID` / `QTCLOUD_AUTH_CLIENT_SECRET`，`client_credentials` 换取、缓存与过期刷新，401 重试一次）；`QTCLOUD_PAY_ADMIN_TOKEN` 仅显式配置时发送 `X-Admin-Token`；不再发送 `X-Service-Token`，移除静态 `SERVICE_TOKEN`
- 服务端地址支持 `QTCLOUD_PAY_API_BASE`（优先级 `--server` > `QTCLOUD_PAY_API_BASE` > `QTPAY_SERVER_URL` > 配置文件 > 默认）
- 对齐 provider `0.1.0` JSON 契约（金额 `money.Money`、账户 `customer_id`/`balance`、交易 `type`/`amount`/`balance_after`、券与代金券、订单 `settle_detail`）
- 新增 `accounts ensure` / `accounts by-customer` 与流水 `--limit` / `--offset`；新增 `pay` 命令组（发起支付、状态查询、退款）；`reconcile --consistency` 全账本一致性检查
- 更新测试覆盖认证头、client_credentials 换取、契约解析与对账；更新 README / AGENTS

## 0.1.0（历史草稿）

- 初始化 Rust 工程：命令树 accounts / recharges / coupons / vouchers / orders / reconcile / config / milestone / completions
- 核心模块：money（元↔分，整数分无浮点误差）、config（参数 > 环境变量 > 配置文件）、退出码约定（0/1/2/3）
- 里程碑验收：`milestone verify M1` 自动执行 M1 验收（创建账户 → 充值 → 幂等拦截 → 余额校验）
- 测试：金额转换、余额一致性、银行流水 CSV 比对
