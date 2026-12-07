// 商品与价格：lite 上架的三件商品。
//
// 事实源：契约 fixtures `tests/fixtures/order.json`（标准库里的产品键与金额，契约唯一权威），
// 同仓 studio 的契约静态载荷 `src/studio/assets/contract/orders.json` 是同一份。
// 产品键（product_id）是契约里的身份，名称是本站的展示口径；改价先改 fixtures，再同步这里。

/** 一件商品。 */
export interface Product {
  /** 契约里的产品键（order.json 的 product_id）。 */
  id: string
  /** 展示名。 */
  name: string
  /** 单价（分，整数）。 */
  priceCents: number
  /** 一句话说明。 */
  summary: string
}

/** 分 → 元（商品价均为整元）。 */
export const yuan = (cents: number): string => String(cents / 100)

/** 上架的三件商品，顺序：课程 99 → 课程组合 999 → 升级服务 900。 */
export const PRODUCTS: Product[] = [
  {
    id: 'course-ai-programming',
    name: 'AI 编程课程',
    priceCents: 9900,
    summary: '单服务：一门课，按课程资格售卖。',
  },
  {
    id: 'bundle-ai-programming-vip',
    name: 'AI 编程课程 · VIP 组合',
    priceCents: 99900,
    summary: '组合：课程与 VIP 权益一起买。',
  },
  {
    id: 'service-vip-upgrade',
    name: '升级 VIP',
    priceCents: 90000,
    summary: '升级服务：在已购课程上补差价升到 VIP。',
  },
]

/** 价格口径（页脚一行）。 */
export const PRICE_NOTE = '价格取自支付契约的产品键与金额，最终以结算账单为准'
