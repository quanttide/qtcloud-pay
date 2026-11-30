# qtcloud_pay_studio

量潮支付工作台客户端 — 管理人员工作台（Flutter，桌面 Windows/macOS + Web 版，Web 部署至 `studio.pay.cloud.quanttide.com`）。

当前页面只有四个：**总览**（里程碑与入口）与**交易 / 订单 / 交付**（按「交易 = 订单 + 交付」模型渲染契约载荷，钱与物分页不混列）。账本 API 客户端（`lib/services/pay_api.dart`）保留为服务端接通层；账户、充值登记、发券、订单结算、对账、参数配置、规则设计七个页面已于 2026-11-30 下线。

## 文档

- [doc/index.md](doc/index.md) — 模块划分设计（screens / widgets / models / services）
- [服务端设计文档](../provider/docs/index.md) — 账本 API 模块划分
- [工作台设计](../../../../data/roadmap/platform/studio.md) — 页面与组件需求来源

## 开发

```bash
flutter pub get
flutter run -d windows   # 或 -d macos
flutter test
```

## 部署

推 `main`（改动 `src/studio/**`）触发 `.github/workflows/deploy-studio.yml`：
analyze + test 门禁 → `flutter build web` → OSS 桶 `qtcloud-pay-studio` → CDN `studio.pay.cloud.quanttide.com`。
分支 / PR 只跑门禁不部署，无手动触发入口。
