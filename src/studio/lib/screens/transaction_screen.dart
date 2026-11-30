import 'package:flutter/material.dart';

import '../models/transaction.dart';
import '../models/delivery.dart';
import '../models/order_record.dart';
import '../services/contract_store.dart';
import '../widgets/money_text.dart';
import '../widgets/status_chip.dart';

/// 交易页：交易 = 订单（钱）+ 交付（物），按 order_id 关联。
///
/// 两栏并排但互不混列：左栏只有钱的字段，右栏只有物的字段。
class TransactionScreen extends StatefulWidget {
  const TransactionScreen({super.key});

  @override
  State<TransactionScreen> createState() => _TransactionScreenState();
}

class _TransactionScreenState extends State<TransactionScreen> {
  late final Future<List<Transaction>> _transactions;

  @override
  void initState() {
    super.initState();
    _transactions = _load();
  }

  Future<List<Transaction>> _load() async {
    const store = ContractStore();
    final results = await Future.wait([
      store.loadOrders(),
      store.loadDeliveries(),
    ]);
    return Transaction.join(
      results[0] as List<OrderRecord>,
      results[1] as List<DeliveryRecord>,
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Transaction>>(
      future: _transactions,
      builder: (context, snap) {
        if (snap.hasError) {
          return Center(child: Text('加载失败：${snap.error}'));
        }
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final transactions = snap.data!;
        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            for (final transaction in transactions) ...[
              _TransactionCard(transaction: transaction),
              const SizedBox(height: 12),
            ],
          ],
        );
      },
    );
  }
}

class _TransactionCard extends StatelessWidget {
  final Transaction transaction;

  const _TransactionCard({required this.transaction});

  @override
  Widget build(BuildContext context) {
    final order = transaction.order;
    final delivery = transaction.delivery;
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  order.orderId,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontFamily: 'monospace',
                  ),
                ),
                const SizedBox(width: 12),
                StatusChip(
                  status: order.refunded ? 'refunded' : order.status,
                  label: order.statusLabel,
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _OrderSide(order: order)),
                const SizedBox(width: 24),
                Container(width: 1, height: 140, color: theme.dividerColor),
                const SizedBox(width: 24),
                Expanded(child: _DeliverySide(delivery: delivery)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 左栏：订单（钱）——谁、买什么、多少钱、哪个渠道。
class _OrderSide extends StatelessWidget {
  final OrderRecord order;

  const _OrderSide({required this.order});

  @override
  Widget build(BuildContext context) {
    final channel = order.channel.isEmpty
        ? '—'
        : order.channelTxnId.isEmpty
        ? order.channel
        : '${order.channel} · ${order.channelTxnId}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('订单（钱）', style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 8),
        _field(context, '账户', order.accountId),
        _field(context, '服务', order.productId),
        _field(
          context,
          '金额',
          '¥${MoneyText.format(order.amountCents)} ${order.currency}',
        ),
        _field(context, '渠道', channel),
      ],
    );
  }
}

/// 右栏：交付（物）——该给什么、发没发、什么时候发。
class _DeliverySide extends StatelessWidget {
  final DeliveryRecord? delivery;

  const _DeliverySide({required this.delivery});

  @override
  Widget build(BuildContext context) {
    final d = delivery;
    if (d == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('交付（物）', style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 8),
          Text(
            '无交付记录——未支付，钱没到物不欠',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).hintColor,
            ),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('交付（物）', style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          children: [
            for (final item in d.items)
              Chip(
                label: Text(item, style: const TextStyle(fontSize: 12)),
                visualDensity: VisualDensity.compact,
              ),
          ],
        ),
        const SizedBox(height: 8),
        _field(context, '状态', d.label),
        _field(context, '发送时间', d.sentAt ?? '—'),
      ],
    );
  }
}

Widget _field(BuildContext context, String label, String value) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 64,
          child: Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: Theme.of(context).hintColor),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontFamily: 'monospace',
              fontSize: 13,
            ),
          ),
        ),
      ],
    ),
  );
}
