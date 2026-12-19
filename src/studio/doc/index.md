# 客户端文档

量潮支付工作台客户端（`qtcloud_pay_studio`）的设计文档集。当前包含登录页、**总览 / 交易 / 订单 / 交付**（按「交易 = 订单 + 交付」模型渲染契约载荷）与 **账户 / 券 / 支付 / 对账** 接入页。

> 账户、充值登记、发券、订单结算、对账、参数配置、规则设计七个页面曾于 2026-11-30 下线；0.1.0-alpha.1 以「账户 / 券 / 支付 / 对账」四页恢复服务端接入，历史设计文档保留。

## 文档导航

| 文档 | 内容 |
|------|------|
| [conventions](conventions.md) | 与服务端契约一致（JSON/枚举/金额/时间）、错误映射 |
| [dashboard](dashboard.md) | 总览页（里程碑状态与三页入口） |

## 相关文档

| 文档 | 位置 | 内容 |
|------|------|------|
| 交付模型 | [data/intention/qtclass/delivery.md](../../../../../data/intention/qtclass/delivery.md) | 交易 = 订单 + 交付、产品 → 交付物规则 |
| 订单契约 | `packages/quanttide-pay-toolkit/tests/fixtures/order.json` | 订单记录契约唯一权威 |
| 服务端设计文档 | [src/provider/docs/index.md](../../provider/docs/index.md) | 账本 API 模块划分（接通契约的事实源） |

## 模块总览

| 层 | 模块 | 目录/文件 | 职责 |
|----|------|-----------|------|
| 应用层 | 入口与导航 | `lib/main.dart` | 应用入口、登录态、左侧导航（总览 / 交易 / 订单 / 交付 / 账户 / 券 / 支付 / 对账） |
| 页面层 | 总览页 | `lib/screens/dashboard_screen.dart` | 里程碑状态与三个工作页入口 |
| 页面层 | 交易页 | `lib/screens/transaction_screen.dart` | 交易 = 订单 + 交付，两栏并排按 `order_id` 关联 |
| 页面层 | 订单页 | `lib/screens/order_list_screen.dart` | 订单契约只读列表（纯钱列，无交付字段） |
| 页面层 | 交付页 | `lib/screens/delivery_screen.dart` | 交付记录只读列表（纯物列，无金额字段） |
| 页面层 | 登录页 | `lib/pages/login_page.dart` | qtcloud-auth 账号密码登录 |
| 页面层 | 账户页 | `lib/screens/accounts_screen.dart` | 按 `customer_id` 查建账户、查看余额与交易流水 |
| 页面层 | 券页 | `lib/screens/coupons_screen.dart` | 优惠券 / 代金券查询与发放 |
| 页面层 | 支付页 | `lib/screens/payments_screen.dart` | 订单查询、支付状态查询、渠道退款 |
| 页面层 | 对账页 | `lib/screens/reconcile_screen.dart` | 一致性检查与银行流水核对 |
| 模型层 | 契约模型 | `lib/models/order_record.dart` / `delivery.dart` / `transaction.dart` | 订单/交付契约解析（未知值拒绝）与交易关联 |
| 模型层 | 账本模型 | `lib/models/ledger_entry.dart` 等 | 账本流水与券/账户等服务端契约模型（接通层） |
| 服务层 | 契约载荷仓 | `lib/services/contract_store.dart` | 读 `assets/contract/` 静态载荷，provider 接通后换源 |
| 服务层 | 认证与账本 API 客户端 | `lib/services/pay_auth.dart`、`pay_api.dart` / `pay_store.dart` | 登录换取 JWT；封装账本/渠道端点、Bearer 认证与错误映射 |
| 组件层 | 复用组件 | `lib/widgets/` | 金额（`MoneyText`）、状态（`StatusChip`）、统计卡等 |

页面只认模型形状，数据源当前为静态载荷；与服务端 JSON 契约一致的部分见 [conventions](conventions.md)。

## 目录结构

```
src/studio/
├── lib/
│   ├── main.dart                  ← 应用入口 + 左侧导航
│   ├── screens/                   ← 页面层（四个）
│   │   ├── dashboard_screen.dart
│   │   ├── transaction_screen.dart
│   │   ├── order_list_screen.dart
│   │   └── delivery_screen.dart
│   ├── models/
│   │   ├── transaction.dart       ← 交易 = 订单 + 交付
│   │   ├── order_record.dart      ← 订单契约（钱）
│   │   ├── delivery.dart          ← 交付记录（物）
│   │   ├── ledger_entry.dart      ← 账本流水（原 Transaction，更名避让）
│   │   └── …                      ← 服务端契约模型（接通层）
│   ├── services/
│   │   ├── contract_store.dart    ← 契约静态载荷
│   │   └── pay_api.dart / pay_store.dart / local_draft_store.dart
│   └── widgets/
├── assets/contract/               ← 订单（标准库 fixtures）与交付记录载荷
├── doc/                           ← 设计文档（本目录）
├── test/
├── pubspec.yaml
└── README.md
```

## 扩展新页面

`screens/` 加文件 → `main.dart` 注册导航项与 `_buildPage` 分支 → 复用 `widgets/` → 数据接 provider 时在 `services/` 加取数方法 → 登记到「模块总览」→ `test/` 加 widget 测试。

模型解析一律拒绝未知值（状态/渠道/交付状态不兜底），金额整数分，展示经 `MoneyText`。
