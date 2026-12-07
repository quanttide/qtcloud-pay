# CHANGELOG

## [0.1.0-alpha.1] - 2026-12-07

### Added

- 商品与价格上站（`src/lite`）：底部两页签——商品（公开，不用登录）+ 钱包（登录后看余额与流水）。商品页三件商品及价格：一对一咨询预约（职级档位 100–500 元/小时，五档）、超额申请额度（立项免费 1 次 / 交付免费 3 次，超出 100 元/次）、日常课程（100 元/次）；价格投影自领域仓计价档案的 `redemption` 段（`lib/data/catalog.dart`），改价先改档案再同步
- 钱包入口收进页签：未登录时给登录提示，登录复用统一账号入口（qtcloud-auth `/oauth/token`）；商品页不需要登录
- 部署链路：`lite/*` tag → `.github/workflows/deploy-lite.yml`（Terraform 建桶 / CDN / DNS → `flutter build web` → 上传 OSS → 刷 CDN），域名 `lite.pay.cloud.quanttide.com`；IaC 见 `manifests/terraform/lite.tf`（桶 `qtcloud-pay-lite` + CDN 私有回源 + 根路径改写 + CNAME）
