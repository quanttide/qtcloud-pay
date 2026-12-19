# provider

qtcloud-pay 支付提供商服务，卖课场景支付接入。

按标准 Go 项目布局组织：`cmd/` 为入口，`internal/` 为私有应用和库代码（外部不可导入）。

## 接口

```go
type Provider interface {
    Name() string
    Pay(ctx context.Context, req *PayRequest) (*PayResponse, error)
    Query(ctx context.Context, orderID string) (*OrderStatus, error)
    Refund(ctx context.Context, req *RefundRequest) (*RefundResponse, error)
}
```

## 实现

| 渠道 | 包 | 场景 |
|------|-----|------|
| 微信支付 JSAPI | `internal/channel/wechat` | 公众号/小程序卖课 |
| 支付宝网页支付 | `internal/channel/alipay` | PC 端卖课 |

两个实现都分别暴露了原生类型的方法（如 `wechat.Client.JSAPIPay`），也提供了 `Provider` 接口的适配器（`channel.NewWechatPay` / `channel.NewAlipayPay`）。

## 结构

```
provider/
├── cmd/
│   └── server/
│       └── main.go              ← 入口：加载配置，组装依赖，启动服务
├── internal/                    ← 私有应用和库代码，外部不可导入
│   ├── account/                 ← 账户与余额（充值登记、余额查询）
│   ├── transaction/             ← 交易账本（账本写入唯一入口、流水）
│   ├── coupon/                  ← 优惠券（折扣/满减，发放与核销）
│   ├── voucher/                 ← 代金券（面值抵现，发放与抵现）
│   ├── transfer/                ← 代金券转赠（购买、审核、再发行）
│   ├── billing/                 ← 计费规则（抵扣顺序与计算）
│   ├── order/                   ← 订单与结算（单事务编排）
│   ├── reconciliation/          ← 对账与可查（一致性校验、账单）
│   ├── security/                ← SECRET_KEY、JWT 校验、RBAC 权限中间件
│   ├── channel/                 ← 支付渠道模块
│   │   ├── transport.go         ← HTTP handler（参数绑定、协议转换）
│   │   ├── service.go           ← Provider 接口
│   │   ├── adapters.go          ← 微信/支付宝适配器（实现 Provider 接口）
│   │   ├── model.go             ← 请求/响应模型（DTO）
│   │   ├── transport_test.go    ← API 测试
│   │   ├── service_test.go      ← 适配器测试（mock transport）
│   │   ├── wechat/              ← 微信支付渠道实现
│   │   │   ├── wechat.go
│   │   │   └── wechat_test.go
│   │   └── alipay/              ← 支付宝渠道实现
│   │       ├── alipay.go
│   │       └── alipay_test.go
│   └── middleware/              ← 已迁移到标准库 pkg/middleware
├── docs/                        ← 设计文档（总览 + 各模块实现）
├── go.mod
├── go.sum
├── Makefile
└── README.md
```

各账本模块均按 `transport / service / repository / model + gorm/` 组织，repository 用 GORM 实现（开发 SQLite / 生产 PostgreSQL 方言切换），详见 [docs](docs/index.md)。

## 使用

### 运行服务

配置通过环境变量注入，渠道由 `-channel` 指定：

```sh
# 微信 JSAPI 渠道（公众号/小程序）
SECRET_KEY=本服务强随机密钥 \
WECHAT_APP_ID=wx... WECHAT_MCH_ID=商户号 WECHAT_API_V3_KEY=... \
WECHAT_MCH_KEY="$(cat mch_private_key.pem)" WECHAT_MCH_CERT="$(cat mch_cert.pem)" \
WECHAT_NOTIFY_URL=https://example.com/wechat/notify \
go run ./cmd/server -addr :8080 -channel wechat
```

```sh
# 支付宝网页支付渠道（PC）
SECRET_KEY=本服务强随机密钥 \
ALIPAY_APP_ID=2021... ALIPAY_PRIVATE_KEY="$(cat app_private_key.pem)" \
ALIPAY_PUBLIC_KEY="$(cat alipay_public_key.pem)" \
ALIPAY_NOTIFY_URL=https://example.com/alipay/notify \
ALIPAY_RETURN_URL=https://example.com/order/complete \
go run ./cmd/server -addr :8080 -channel alipay
```

或使用 Makefile：

```sh
make build && ./bin/provider-server -addr :8080 -channel wechat
```

### Docker 部署

```sh
make docker-build

# 运行（开发库 SQLite，挂载持久化目录）
make docker-run

# 或一键 compose（构建 + 启动，便于本地开发验证）
make docker-up    # docker compose up -d --build
make docker-down  # 停止
```

```sh
# 生产：环境变量注入（见上文配置说明），PostgreSQL 或 SQLite 均可
# docker run -d -p 8080:8080 \
#   -e DB_DRIVER=postgres -e DATABASE_URL=postgres://user:pass@host:5432/pay \
#   -e SECRET_KEY=... \
#   qtcloud-pay-provider:latest -addr :8080
```

> 镜像基于 alpine（musl libc）：`mattn/go-sqlite3` 依赖 CGO，构建阶段已内置 gcc 工具链；运行时以非 root 用户（`app`）执行。

### API

#### 账本核心（M1–M4）

| 方法 | 路径 | 说明 |
|------|------|------|
| POST | `/accounts` | 创建账户 |
| POST | `/customers/{customer_id}/account` | 按 `customer_id` 幂等查建账户（已存在 200 / 新建 201） |
| POST | `/accounts/{id}/recharges` | 充值登记（对公打款入账，凭证号幂等） |
| POST | `/accounts/{id}/refunds` | 退款登记（多退：对公退款出账，凭证号幂等，余额不足 422） |
| GET | `/accounts/{id}` | 账户与余额 |
| GET | `/accounts/{id}/transactions` | 交易流水 |
| POST | `/accounts/{id}/coupons` | 发放优惠券（批量，批次号幂等） |
| GET | `/accounts/{id}/coupons` | 查询优惠券 |
| POST | `/accounts/{id}/vouchers` | 发放代金券（批量，批次号幂等） |
| GET | `/accounts/{id}/vouchers` | 查询代金券 |
| POST | `/orders` | 下单并结算（订单号幂等） |
| GET | `/orders/{id}` | 订单与结算明细 |
| GET | `/accounts/{id}/statement` | 账单导出 |
| GET | `/reconcile/consistency` | 余额-交易一致性校验 |
| POST | `/reconcile/bank` | 对公打款核对（银行流水 CSV） |

#### 支付渠道

| 方法 | 路径 | 说明 |
|------|------|------|
| POST | `/pay` | 发起支付，返回支付链接/前端调起参数 |
| GET | `/query/{order_id}` | 查询订单状态 |
| POST | `/refund` | 申请退款 |

金额单位：账本核心 API 的金额为结构化 `money.Money`（`{"amount": 整数分, "currency": "CNY"}`），内部同样以整数分存储；渠道 `/pay` 的 `amount` 仍为元；`POST /reconcile/bank` 的 CSV 金额为分（`amount_cents`）。

### 鉴权

生产入口强制要求 `SECRET_KEY`。除 `GET /healthz` 外，账本、支付渠道、对账、规则管理和权限管理 API 均需 `Authorization: Bearer {token}` 或匹配的 `X-Admin-Token`；匿名为 401，已认证无权限为 403。服务接入方使用 qtcloud-auth `client_credentials` 签发的短期服务 JWT，`scope=pay:provider` 映射 `provider` 角色，角色和权限矩阵见 [docs/security.md](docs/security.md)。

## 测试

三层测试，覆盖同一份测试设计（[tests.md](../../../../data/roadmap/platform/tests.md) 的 TC-A/B/C/X）：

| 层 | 位置 | 说明 |
|----|------|------|
| 单元测试 | 各包 `*_test.go` | 服务逻辑 + GORM repository（SQLite `:memory:`），覆盖率 ≥95% |
| Go 集成测试 | `internal/itest/` | 真库 + 全模块真实组装，`httptest` 驱动 HTTP 链路 |
| Python 端到端 | `../../tests/` | **编译并启动真实二进制**，经 HTTP API 访问（`uv run pytest tests/`） |

运行：

```sh
# Go 单测 + 集成测试
make test

# Python 端到端（依赖 Go toolchain + uv）
cd ../../ && uv run pytest tests/
```

## 已实现能力

| 功能 | 微信 JSAPI | 支付宝网页支付 |
|------|-----------|---------------|
| 下单 | `JSAPIPay` → prepay_id + 前端调起参数 | `PagePay` → HTML 表单 / `WapPay` → HTML 表单 |
| 查询 | `QueryOrder` / `QueryOrderByOutTradeNo` | `QueryOrder` |
| 退款 | `Refund` | `Refund` |
| 通知解析 | `ParseNotify`（AES-GCM 解密 + 验签） | `VerifyNotify`（RSA2 验签） |
