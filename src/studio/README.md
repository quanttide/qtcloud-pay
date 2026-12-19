# qtcloud_pay_studio

量潮支付工作台客户端 — 管理人员工作台（Flutter，桌面 Windows/macOS + Web 版，Web 部署至 `studio.pay.cloud.quanttide.com`）。

当前包含：登录页（qtcloud-auth 账号密码登录）与 **总览 / 交易 / 订单 / 交付**（按「交易 = 订单 + 交付」模型渲染契约载荷）及 **账户 / 券 / 支付 / 对账** 接入页。

- 服务端地址：`QTCLOUD_PAY_API_BASE`（构建时 `--dart-define` 注入，缺省本地）
- 身份服务：`QTCLOUD_AUTH_BASE_URL`（默认 `https://api.quanttide.com/qtcloud-auth`）
- 登录后请求统一携带 `Authorization: Bearer <JWT>`；不下发 `X-Admin-Token`，不使用服务账号凭据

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
