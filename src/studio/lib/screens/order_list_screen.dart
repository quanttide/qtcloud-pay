import 'package:flutter/material.dart';

import '../models/order_record.dart';
import '../services/contract_store.dart';
import '../widgets/money_text.dart';
import '../widgets/stat_card.dart';
import '../widgets/status_chip.dart';

/// 订单页（支付侧 · 纯钱）：谁 / 买什么 / 多少钱 / 什么状态 / 哪个渠道。
///
/// 交付不在本页——交易 = 订单 + 交付，两页不共用列（物见「交付」页）。
class OrderListScreen extends StatefulWidget {
  const OrderListScreen({super.key});

  @override
  State<OrderListScreen> createState() => _OrderListScreenState();
}

class _OrderListScreenState extends State<OrderListScreen> {
  late final Future<List<OrderRecord>> _orders;

  @override
  void initState() {
    super.initState();
    _orders = const ContractStore().loadOrders();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<OrderRecord>>(
      future: _orders,
      builder: (context, snap) {
        if (snap.hasError) {
          return Center(child: Text('加载失败：${snap.error}'));
        }
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final orders = snap.data!;
        final received = orders
            .where((o) => o.paid && !o.refunded)
            .fold<int>(0, (s, o) => s + o.amountCents);
        final pending = orders
            .where((o) => !o.paid)
            .fold<int>(0, (s, o) => s + o.amountCents);

        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Row(
              children: [
                StatCard(label: '订单', value: '${orders.length}'),
                const SizedBox(width: 12),
                StatCard(label: '已收', value: '¥${MoneyText.format(received)}'),
                const SizedBox(width: 12),
                StatCard(label: '待付', value: '¥${MoneyText.format(pending)}'),
              ],
            ),
            const SizedBox(height: 16),
            Card(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columns: const [
                    DataColumn(label: Text('订单号')),
                    DataColumn(label: Text('账户')),
                    DataColumn(label: Text('服务')),
                    DataColumn(label: Text('金额')),
                    DataColumn(label: Text('状态')),
                    DataColumn(label: Text('渠道交易号')),
                  ],
                  rows: [
                    for (final o in orders)
                      DataRow(
                        cells: [
                          DataCell(Text(o.orderId, style: _mono)),
                          DataCell(Text(o.accountId, style: _mono)),
                          DataCell(Text(o.productId, style: _mono)),
                          DataCell(
                            Text(
                              '¥${MoneyText.format(o.amountCents)} ${o.currency}',
                            ),
                          ),
                          DataCell(
                            StatusChip(
                              status: o.refunded ? 'refunded' : o.status,
                              label: o.statusLabel,
                            ),
                          ),
                          DataCell(
                            Text(
                              o.channelTxnId.isEmpty
                                  ? '—'
                                  : '${o.channel} · ${o.channelTxnId}',
                              style: _mono,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

const _mono = TextStyle(fontFamily: 'monospace', fontSize: 12);
