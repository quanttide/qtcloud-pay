# CHANGELOG

## [Unreleased]

### Added

- 交易 / 订单 / 交付三页（`src/studio`）：按「交易 = 订单 + 交付」模型——交易页两栏并排（左钱右物，按 `order_id` 关联）、订单页纯钱列、交付页纯物列；契约静态载荷 `assets/contract/`（订单取标准库 fixtures、交付取交付记录），模型 `OrderRecord`/`DeliveryRecord`/`Transaction` 与 `ContractStore`；新增 `.github/workflows/deploy-studio.yml`（推 main → analyze+test 门禁 → `flutter build web` → OSS `qtcloud-pay-studio` → CDN `studio.pay.cloud.quanttide.com`），已部署上线
- studio 页面下线：账户、充值登记、发券、订单结算、对账、参数配置、规则设计七个页面与其屏幕文件移除，导航收敛为总览 + 交易 / 订单 / 交付，首页只留里程碑与三页入口；账本模型 `Transaction` 更名 `LedgerEntry`——「交易」专指订单 + 交付
- 修复线上白屏：构建改 `flutter build web --no-web-resources-cdn`，CanvasKit 从仓内 `canvaskit/` 加载，不依赖 www.gstatic.com（国外 CDN 不可达时引擎初始化卡死，对齐 qtdata 解法）
- 初始化 Flutter 客户端 `qtcloud_pay_lite`（`src/lite`）：用户端自服务钱包，查看余额与交易流水（自 qtaccount 迁入钱包侧，登录复用统一账号入口）
- 规则设计页（`src/studio`，完全离线）：代金券发放规则草稿存本地 JSON（`~/.qtcloud-pay-studio/rule_drafts.json`），表单设计发放渠道（固定面额/追加奖励）、按服务端 `validatePricingRuleSet` 发放段规则实时预检，校验通过后导出可直接提交的 PUT 请求体；新增模型 `RuleDraft`/`RuleDraftChannel` 与本地仓 `LocalDraftStore`
- 发券页新增「发放规则」只读页签（`src/studio`）：调 `GET /admin/voucher-pricing-rules` 展示发放渠道、触发条件、面额与面额规则，供监管角色（viewer）查看；新增模型 `PricingRuleSet`/`IssuanceChannel` 与解析单元测试
- 初始化 Flutter 客户端 `qtcloud_pay_studio`（`src/studio`）
- Python 端到端测试（`tests/`）：pytest fixture 编译并启动 provider 真实二进制（临时 SQLite 库），覆盖 tests.md 全部 25 个业务场景 TC + 3 冒烟用例；`api.py` 提供纯标准库 HTTP 客户端与账本断言

### Changed

- 代金券计价规则集的两个 GET 端点（列表/详情）不再校验 `X-Admin-Token`：只读由权限中间件按 `rule:read` 把关（viewer 可看发放规则），PUT 录入仍需 admin token

## [0.0.1] - 2026-07-11

阶段晋级至 v0.0.1
