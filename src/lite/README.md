# qtcloud-pay lite · 量潮支付云（lite）

商品与价格的**公开页**——钱包能买什么、多少钱，不用登录就能看。React + Vite + TypeScript 静态站，照 `qtclass-lite` / `qtcloud-business-lite` 惯例。

## 定位

- 面向外部：先看商品与价格，再谈开通
- 只展示，不写入：账本核心与渠道走 `src/provider`，管理工作台走 `src/studio`
- 商品与价格的出处是领域仓计价档案 `redemption` 段，投影在 `src/data/catalog.ts`——改价先改档案再同步，不在站点发明价格

## 上站内容

| 商品 | 计价 |
|------|------|
| 一对一咨询预约 | 按服务者职级档位：初级 100 / 中级 200 / 高级 300 / 资深 400 / 首席 500 元/小时 |
| 超额申请额度 | 立项申请前 1 次免费、交付申请前 3 次免费，之后 100 元/次 |
| 日常课程 | 100 元/次（2026-10-19 起按次用券支付） |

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
