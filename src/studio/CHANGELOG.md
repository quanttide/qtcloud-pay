# Changelog

## [0.1.0-alpha.2] - 2026-12-19

### Added

- 新增「商品」页与 API：列出/录入商品目录（PUT `/products/{id}`），维护课堂/数据/云服务权威定价
- 发券 API 支持 `channel` / `bonus_type` / `source_ref` 元数据，供实践交付发券使用

## [0.1.0-alpha.1] - 2026-12-19

- 登录接入 qtcloud-auth（账号密码换取访问 JWT），401 回登录页、退出清除登录态
- 支付 API 客户端支持 `QTCLOUD_PAY_API_BASE` 注入与统一 Bearer 认证；对齐 provider `0.1.0` 的 `money.Money` 与账户/流水/券/代金券/订单/对账契约
- 新增账户与钱包页、券与代金券页、订单与支付页、对账页：账户按 `customer_id` 幂等查建、流水读取、券/代金券查询与发放、订单查询、支付状态查询、渠道退款、一致性检查与银行流水核对
- 保留既有总览/交易/订单/交付四页与静态契约展示；新增登录、API 与页面测试，更新 `doc/index.md` 与 README
