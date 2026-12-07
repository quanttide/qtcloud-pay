# qtcloud-pay lite · 量潮支付云（lite）

商品与价格的**公开页**——钱包能买什么、多少钱，不用登录就能看。React + Vite + TypeScript 静态站，照 `qtclass-lite` / `qtcloud-business-lite` 惯例。

## 定位

- 面向外部：先看商品与价格，再谈开通
- 只展示，不写入：账本核心与渠道走 `src/provider`，管理工作台走 `src/studio`
- 商品的出处是契约 fixtures `tests/fixtures/order.json`（标准库里的产品键与金额），投影在 `src/data/catalog.ts`——改价先改 fixtures 再同步，不在站点发明价格

## 上站内容

| 商品 | 契约产品键 | 价格 |
|------|-----------|------|
| AI 编程课程 | `course-ai-programming` | 99 元 |
| AI 编程课程 · VIP 组合 | `bundle-ai-programming-vip` | 999 元 |
| 升级 VIP | `service-vip-upgrade` | 900 元 |

## 开发

```bash
npm install
npm run dev      # 本地预览
npm run lint     # eslint
npm test         # vitest
npm run build    # tsc -b && vite build
```

## 部署

推送 `lite/*` tag → `.github/workflows/deploy-lite.yml`（Terraform → `npm ci` + `vite build` → 上传 OSS → 刷 CDN）：

- 线上：<https://lite.pay.cloud.quanttide.com>
- 桶：`qtcloud-pay-lite`；IaC 见 `manifests/terraform/lite.tf`
- 证书：三层子域，`*.quanttide.com` 泛域名不覆盖，须 acme.sh 单域名证书（reloadcmd `~/.acme.sh/deploy-cdn-cert-pay-cloud-lite.sh`）
