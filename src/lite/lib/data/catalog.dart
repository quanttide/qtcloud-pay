// 商品与价格：钱包能买的东西与定价。
//
// 数据源：领域仓 `data/profile/qtclass/voucher-pricing.json` 的 `redemption` 段
// （计价的唯一事实源）。本文件只是投影——改价先改档案，再同步这里，
// 不在客户端发明第二套价格，也不新增档案里没有的商品。

/// 咨询按「服务者职级档位」计价（价格挂在人的档位上，不挂在商品上）。
class RankPrice {
  const RankPrice({
    required this.rank,
    required this.rankLabel,
    required this.priceCents,
  });

  /// 档位键（档案 `rank`，如 senior）。
  final String rank;

  /// 档位中文名（如 资深）。
  final String rankLabel;

  /// 每小时价格（分）。
  final int priceCents;

  /// 每小时价格（元，档案价格均为整元）。
  String get priceYuan => (priceCents ~/ 100).toString();

  /// 展示用价格，如「500 元/小时」。
  String get pricePerHour => '$priceYuan 元/小时';
}

/// 配额类商品的免费额度与超额单价（分）。
class Quota {
  const Quota({
    required this.name,
    required this.freeLimit,
    required this.exceedPriceCents,
  });

  final String name;
  final int freeLimit;
  final int exceedPriceCents;

  String get summary =>
      '$name：前 $freeLimit 次免费，之后 ${exceedPriceCents ~/ 100} 元/次';
}

/// 一件商品（= 钱包的一个消费场景）。
class Product {
  const Product({
    required this.id,
    required this.name,
    required this.priceDisplay,
    required this.pricingModel,
    this.rankPrices = const [],
    this.quotas = const [],
    this.note = '',
  });

  /// 档案里的场景键（如 one_on_one_consultation）。
  final String id;
  final String name;

  /// 一句话价格（如「按职级档位 100–500 元/小时」）。
  final String priceDisplay;

  /// 计价模型（档案 `pricing_model`）：per_hour_by_rank / per_count_flat。
  final String pricingModel;

  final List<RankPrice> rankPrices;
  final List<Quota> quotas;
  final String note;

  /// 按职级计价：价格从低到高列档位。
  bool get isRankPriced => pricingModel == 'per_hour_by_rank';
}

/// 商品与价格表（顺序照档案：咨询 → 超额额度 → 日常课程）。
const List<Product> catalogProducts = <Product>[
  Product(
    id: 'one_on_one_consultation',
    name: '一对一咨询预约',
    priceDisplay: '按职级档位 100–500 元/小时',
    pricingModel: 'per_hour_by_rank',
    rankPrices: <RankPrice>[
      RankPrice(rank: 'junior', rankLabel: '初级', priceCents: 10000),
      RankPrice(rank: 'intermediate', rankLabel: '中级', priceCents: 20000),
      RankPrice(rank: 'advanced', rankLabel: '高级', priceCents: 30000),
      RankPrice(rank: 'senior', rankLabel: '资深', priceCents: 40000),
      RankPrice(rank: 'chief', rankLabel: '首席', priceCents: 50000),
    ],
    note: '价格锚点是服务者职级档位；群内提问免费，不消耗代金券。',
  ),
  Product(
    id: 'extra_application_quota',
    name: '超额申请额度',
    priceDisplay: '超出免费额度的部分 100 元/次',
    pricingModel: 'per_count_flat',
    quotas: <Quota>[
      Quota(name: '立项申请', freeLimit: 1, exceedPriceCents: 10000),
      Quota(name: '交付申请', freeLimit: 3, exceedPriceCents: 10000),
    ],
    note: '免费额度内不收费；超额部分是代金券的核销事件。',
  ),
  Product(
    id: 'daily_course',
    name: '日常课程',
    priceDisplay: '100 元/次',
    pricingModel: 'per_count_flat',
    note: '按次计价，不分时长与职级；2026-10-19 起改为按次用券支付。',
  ),
];

/// 价格口径说明（页脚一行），来源见文件头。
const String catalogSource = '定价以量潮课堂计价事实为准，最终以结算账单为准';
