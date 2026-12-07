# CHANGELOG

## [0.1.0-alpha.3] - 2026-12-07

### Changed

- 商品换血：下架一对一咨询预约（职级档位价）、超额申请额度、日常课程三件；上架契约里的三件——AI 编程课程 99 元（`course-ai-programming`）、AI 编程课程 · VIP 组合 999 元（`bundle-ai-programming-vip`）、升级 VIP 900 元（`service-vip-upgrade`）。价格事实源改为契约 fixtures `tests/fixtures/order.json` 的产品键与金额

## [0.1.0-alpha.2] - 2026-12-07

### Changed

- lite 改用 React + Vite + TypeScript（照 `qtclass-lite` / `qtcloud-business-lite` 惯例），不再用 Flutter：单页「商品与价格」，公开可读，无登录；Flutter 的钱包客户端随之下线（历史见 `lite/v0.1.0-alpha.1`，代码在 git 里可回溯）
- 部署链路同批改：`deploy-lite.yml` 的构建从 `flutter build web` 换成 `npm ci` + `vite build`，门禁换成 `eslint` + `vitest`，上传 `dist/`

## [0.1.0-alpha.1] - 2026-12-07

### Added

- 商品与价格上站：三件商品及价格——一对一咨询预约（职级档位 100–500 元/小时，五档）、超额申请额度（立项免费 1 次 / 交付免费 3 次，超出 100 元/次）、日常课程（100 元/次）；价格投影自领域仓计价档案的 `redemption` 段
- 部署链路：`lite/*` tag → `.github/workflows/deploy-lite.yml`（Terraform 建桶 / CDN / DNS → 构建 → 上传 OSS → 刷 CDN），域名 `lite.pay.cloud.quanttide.com`；IaC 见 `manifests/terraform/lite.tf`（桶 `qtcloud-pay-lite` + CDN 私有回源 + 根路径改写 + CNAME）
