// 商品与价格数据测试：锁住档案里的价格口径（投影不得与计价事实走样）。

import 'package:flutter_test/flutter_test.dart';

import 'package:qtcloud_pay_lite/data/catalog.dart';

void main() {
  test('三件商品，顺序照档案（咨询 → 超额额度 → 日常课程）', () {
    expect(catalogProducts.map((p) => p.id).toList(), <String>[
      'one_on_one_consultation',
      'extra_application_quota',
      'daily_course',
    ]);
  });

  test('一对一咨询按职级档位计价：五档，100–500 元/小时', () {
    final consult = catalogProducts.firstWhere(
      (p) => p.id == 'one_on_one_consultation',
    );
    expect(consult.isRankPriced, isTrue);
    expect(consult.rankPrices.length, 5);
    expect(consult.rankPrices.first.pricePerHour, '100 元/小时');
    expect(consult.rankPrices.last.pricePerHour, '500 元/小时');
    expect(consult.priceDisplay, '按职级档位 100–500 元/小时');
    // 档位价递增，且都是整元
    for (var i = 1; i < consult.rankPrices.length; i++) {
      expect(
        consult.rankPrices[i].priceCents > consult.rankPrices[i - 1].priceCents,
        isTrue,
      );
    }
    for (final r in consult.rankPrices) {
      expect(r.priceCents % 100, 0);
    }
  });

  test('超额申请额度：立项免费 1 次、交付免费 3 次，超出均 100 元/次', () {
    final quota = catalogProducts.firstWhere(
      (p) => p.id == 'extra_application_quota',
    );
    expect(quota.quotas.length, 2);
    expect(quota.quotas[0].summary, '立项申请：前 1 次免费，之后 100 元/次');
    expect(quota.quotas[1].summary, '交付申请：前 3 次免费，之后 100 元/次');
    for (final q in quota.quotas) {
      expect(q.exceedPriceCents, 10000);
    }
  });

  test('日常课程：100 元/次，按次计价', () {
    final course = catalogProducts.firstWhere((p) => p.id == 'daily_course');
    expect(course.priceDisplay, '100 元/次');
    expect(course.pricingModel, 'per_count_flat');
    expect(course.rankPrices, isEmpty);
    expect(course.quotas, isEmpty);
  });

  test('每件商品都有价格与说明，不出现空卡片', () {
    for (final p in catalogProducts) {
      expect(p.name.isNotEmpty, isTrue);
      expect(p.priceDisplay.isNotEmpty, isTrue);
      expect(p.note.isNotEmpty, isTrue);
    }
  });
}
