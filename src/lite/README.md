# qtcloud-pay lite · 量潮钱包（lite）

用户端自服务客户端（Flutter）——**商品与价格公开看，钱包登录后管自己的钱**。底部两个页签：

| 页签 | 内容 | 要不要登录 |
|------|------|-----------|
| 商品 | 商品与价格（咨询职级档位价、超额申请额度、日常课程） | 不用 |
| 钱包 | 余额、交易流水（只读） | 要 |

## 定位

- 面向普通用户：先看能买什么、多少钱，再看自己有多少钱
- 商品与价格的出处是领域仓计价档案的 `redemption` 段（投影在 `lib/data/catalog.dart`）——改价先改档案，不在客户端发明价格
- 登录复用统一账号入口（qtcloud-auth `/oauth/token`），customerId 取 userinfo 的 sub
- 管理人员图形化工作台走同仓 `src/studio`；账本核心与渠道走 `src/provider`
- 前身是 `domains/quanttide-auth/apps/qtaccount`（账号+钱包双 tab 一体），按域拆分后钱包侧落此

## 开发

```bash
flutter pub get
flutter run -d linux --dart-define=QTCLOUD_AUTH_BASE_URL=http://localhost:8080 --dart-define=QTCLOUD_PAY_BASE_URL=http://localhost:8080
flutter test
```

## 部署

推送 `lite/*` tag → `.github/workflows/deploy-lite.yml`（Terraform → `flutter build web` → OSS → 刷 CDN）：

- 线上：<https://lite.pay.cloud.quanttide.com>
- 桶：`qtcloud-pay-lite`；IaC 见 `manifests/terraform/lite.tf`
- 证书：三层子域，`*.quanttide.com` 泛域名不覆盖，须 acme.sh 单域名证书
- 构建期注入 `QTCLOUD_AUTH_BASE_URL` / `QTCLOUD_PAY_BASE_URL`（系统级 API 网关口径）；网关上线前钱包页签显示加载失败，商品页是纯静态不受影响
