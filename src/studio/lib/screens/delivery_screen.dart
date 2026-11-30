import 'package:flutter/material.dart';

import '../models/delivery.dart';
import '../services/contract_store.dart';
import '../widgets/stat_card.dart';
import '../widgets/status_chip.dart';

/// 交付页（课堂侧 · 纯物）：该给什么、发没发、什么时候发。
///
/// 金额不在本页——交易 = 订单 + 交付，两页不共用列（钱见「订单」页）。
class DeliveryScreen extends StatefulWidget {
  const DeliveryScreen({super.key});

  @override
  State<DeliveryScreen> createState() => _DeliveryScreenState();
}

class _DeliveryScreenState extends State<DeliveryScreen> {
  late final Future<List<DeliveryRecord>> _deliveries;

  @override
  void initState() {
    super.initState();
    _deliveries = const ContractStore().loadDeliveries();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<DeliveryRecord>>(
      future: _deliveries,
      builder: (context, snap) {
        if (snap.hasError) {
          return Center(child: Text('加载失败：${snap.error}'));
        }
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final deliveries = snap.data!;
        final sent = deliveries.where((d) => d.state == 'sent').length;
        final owed = deliveries.where((d) => d.owed).length;

        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Row(
              children: [
                StatCard(label: '交付单', value: '${deliveries.length}'),
                const SizedBox(width: 12),
                StatCard(label: '已发', value: '$sent'),
                const SizedBox(width: 12),
                StatCard(label: '欠账（待发）', value: '$owed'),
              ],
            ),
            const SizedBox(height: 16),
            if (deliveries.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('暂无交付记录——没支付的订单不欠交付'),
                ),
              )
            else
              Card(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columns: const [
                      DataColumn(label: Text('订单号')),
                      DataColumn(label: Text('交付物')),
                      DataColumn(label: Text('状态')),
                      DataColumn(label: Text('发送时间')),
                    ],
                    rows: [
                      for (final d in deliveries)
                        DataRow(
                          cells: [
                            DataCell(Text(d.orderId, style: _mono)),
                            DataCell(
                              Wrap(
                                spacing: 6,
                                children: [
                                  for (final item in d.items)
                                    Chip(
                                      label: Text(
                                        item,
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                      visualDensity: VisualDensity.compact,
                                    ),
                                ],
                              ),
                            ),
                            DataCell(StatusChip(status: d.state)),
                            DataCell(Text(d.sentAt ?? '—', style: _mono)),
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
