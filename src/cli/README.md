# qtcloud-pay-cli

量潮支付账本核心命令行工作台 — 命令 `qtcloud-pay`。

设计文档：[data/roadmap/platform/cli.md](../../../../data/roadmap/platform/cli.md)

## 构建

```sh
cargo build --release
```

## 使用

```sh
qtcloud-pay --help
qtcloud-pay accounts ensure --customer-id <sub>
qtcloud-pay accounts get <账户>
qtcloud-pay accounts transactions <账户> --limit 20 --offset 0
qtcloud-pay recharges create <账户> --amount 100.00 --receipt-no 20260802-001
qtcloud-pay coupons list <账户>
qtcloud-pay orders get <订单>
qtcloud-pay pay query <订单>
qtcloud-pay reconcile <账户>... --bank bank.csv
qtcloud-pay reconcile --consistency
```

- 服务端地址优先级：`--server` > `QTCLOUD_PAY_API_BASE` > 兼容 `QTPAY_SERVER_URL` > `~/.config/qtcloud-pay/config.toml` > 默认 `http://localhost:8080`
- 认证：`--token` / `QTCLOUD_PAY_TOKEN`（用户 JWT）；`QTCLOUD_AUTH_CLIENT_ID` + `QTCLOUD_AUTH_CLIENT_SECRET` + `QTCLOUD_AUTH_BASE_URL`（服务账号 `client_credentials`，自动换取/刷新）；`QTCLOUD_PAY_ADMIN_TOKEN` 仅在显式配置时作为 `X-Admin-Token` 发送
- 退出码：0 成功 / 1 业务错误 / 2 用法错误 / 3 网络与服务端错误
- 里程碑验收：`qtcloud-pay milestone verify M1` 自动执行 M1 验收（在测试环境执行）

## 测试

```sh
cargo test
```

## 许可

Apache 2.0
