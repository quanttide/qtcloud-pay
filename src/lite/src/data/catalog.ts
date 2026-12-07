// 商品与价格：钱包能买的东西与定价。
//
// 数据源：领域仓 `data/profile/qtclass/voucher-pricing.json` 的 `redemption` 段
// （计价的唯一事实源）。本文件只是投影——改价先改档案，再同步这里，
// 不在站点发明第二套价格，也不新增档案里没有的商品。

/** 咨询按「服务者职级档位」计价（价格挂在人的档位上，不挂在商品上）。 */
export interface RankPrice {
  /** 档位键（档案 `rank`，如 senior）。 */
  rank: string
  /** 档位中文名（如 资深）。 */
  rankLabel: string
  /** 每小时价格（分）。 */
  priceCents: number
}

/** 配额类商品的免费额度与超额单价（分）。 */
export interface Quota {
  name: string
  freeLimit: number
  exceedPriceCents: number
}

/** 一件商品（= 一个消费场景）。 */
export interface Product {
  /** 档案里的场景键（如 one_on_one_consultation）。 */
  id: string
  name: string
  /** 一句话价格（如「按职级档位 100–500 元/小时」）。 */
  priceDisplay: string
  /** 计价模型（档案 `pricing_model`）：per_hour_by_rank / per_count_flat。 */
  pricingModel: 'per_hour_by_rank' | 'per_count_flat'
  rankPrices?: RankPrice[]
  quotas?: Quota[]
  note: string
}

/** 分 → 元（档案价格均为整元）。 */
export const yuan = (cents: number): string => String(cents / 100)

/** 每小时价格，如「500 元/小时」。 */
export const perHour = (cents: number): string => `${yuan(cents)} 元/小时`

/** 配额说明，如「立项申请：前 1 次免费，之后 100 元/次」。 */
export const quotaSummary = (q: Quota): string =>
  `${q.name}：前 ${q.freeLimit} 次免费，之后 ${yuan(q.exceedPriceCents)} 元/次`

/** 商品与价格表（顺序照档案：咨询 → 超额额度 → 日常课程）。 */
export const PRODUCTS: Product[] = [
  {
    id: 'one_on_one_consultation',
    name: '一对一咨询预约',
    priceDisplay: '按职级档位 100–500 元/小时',
    pricingModel: 'per_hour_by_rank',
    rankPrices: [
      { rank: 'junior', rankLabel: '初级', priceCents: 10000 },
      { rank: 'intermediate', rankLabel: '中级', priceCents: 20000 },
      { rank: 'advanced', rankLabel: '高级', priceCents: 30000 },
      { rank: 'senior', rankLabel: '资深', priceCents: 40000 },
      { rank: 'chief', rankLabel: '首席', priceCents: 50000 },
    ],
    note: '价格锚点是服务者职级档位；群内提问免费，不消耗代金券。',
  },
  {
    id: 'extra_application_quota',
    name: '超额申请额度',
    priceDisplay: '超出免费额度的部分 100 元/次',
    pricingModel: 'per_count_flat',
    quotas: [
      { name: '立项申请', freeLimit: 1, exceedPriceCents: 10000 },
      { name: '交付申请', freeLimit: 3, exceedPriceCents: 10000 },
    ],
    note: '免费额度内不收费；超额部分是代金券的核销事件。',
  },
  {
    id: 'daily_course',
    name: '日常课程',
    priceDisplay: '100 元/次',
    pricingModel: 'per_count_flat',
    note: '按次计价，不分时长与职级；2026-10-19 起改为按次用券支付。',
  },
]

/** 价格口径（页脚一行），事实源见文件头。 */
export const PRICE_NOTE = '定价以量潮课堂计价事实为准，最终以结算账单为准'
