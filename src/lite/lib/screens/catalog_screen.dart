// 商品与价格页：钱包能买什么、多少钱（公开可看，不需要登录）。
// 数据来自 data/catalog.dart（投影自领域仓计价档案）；钱包入口在底部页签。

import 'package:flutter/material.dart';

import '../data/catalog.dart';

class CatalogScreen extends StatelessWidget {
  const CatalogScreen({super.key, required this.onOpenWallet});

  /// 跳到底部「钱包」页签。
  final VoidCallback onOpenWallet;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        const Text(
          '商品与价格',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        const Text(
          '钱包里的钱和代金券，花在下面这几件事上。',
          style: TextStyle(color: Colors.grey, fontSize: 13),
        ),
        const SizedBox(height: 16),
        ...catalogProducts.map((p) => _ProductCard(product: p)),
        const SizedBox(height: 8),
        Text(
          catalogSource,
          style: const TextStyle(color: Colors.grey, fontSize: 12),
        ),
        const SizedBox(height: 16),
        OutlinedButton(
          onPressed: onOpenWallet,
          child: const Text('查看我的钱包'),
        ),
      ],
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    product.name,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  product.priceDisplay,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: Colors.teal,
                  ),
                ),
              ],
            ),
            if (product.rankPrices.isNotEmpty) ...[
              const SizedBox(height: 12),
              ...product.rankPrices.map(
                (r) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(r.rankLabel, style: const TextStyle(fontSize: 13)),
                      ),
                      Text(r.pricePerHour, style: const TextStyle(fontSize: 13)),
                    ],
                  ),
                ),
              ),
            ],
            if (product.quotas.isNotEmpty) ...[
              const SizedBox(height: 12),
              ...product.quotas.map(
                (q) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text(q.summary, style: const TextStyle(fontSize: 13)),
                ),
              ),
            ],
            if (product.note.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                product.note,
                style: const TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
