import 'package:flutter/material.dart';

import '../widgets/milestone_card.dart';

/// 总览页：里程碑状态与三个工作页（交易 / 订单 / 交付）入口。
class DashboardScreen extends StatelessWidget {
  final void Function(int index) onNavigate;

  const DashboardScreen({super.key, required this.onNavigate});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '账本核心工作台 v0.1.0',
            style: Theme.of(
              context,
            ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            '交易 = 订单 + 交付 · 钱与物各一页',
            style: TextStyle(color: Colors.grey.shade600),
          ),
          const SizedBox(height: 24),
          Text('里程碑进度', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          const MilestoneCard(
            id: 'M1',
            name: '账户与账本',
            status: MilestoneStatus.inProgress,
          ),
          const MilestoneCard(
            id: 'M2',
            name: '优惠券与代金券',
            status: MilestoneStatus.notStarted,
          ),
          const MilestoneCard(
            id: 'M3',
            name: '订单与计费规则',
            status: MilestoneStatus.notStarted,
          ),
          const MilestoneCard(
            id: 'M4',
            name: '对账与可查',
            status: MilestoneStatus.notStarted,
          ),
          const MilestoneCard(
            id: 'M5',
            name: '支付通道对接（v0.2.0）',
            status: MilestoneStatus.notStarted,
          ),
          const SizedBox(height: 24),
          Text('快捷入口', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _action(context, Icons.handshake, '交易', () => onNavigate(1)),
              _action(context, Icons.receipt, '订单', () => onNavigate(2)),
              _action(context, Icons.outbox, '交付', () => onNavigate(3)),
              _action(
                context,
                Icons.account_balance_wallet,
                '账户',
                () => onNavigate(4),
              ),
              _action(
                context,
                Icons.confirmation_number,
                '券',
                () => onNavigate(5),
              ),
              _action(context, Icons.payments, '支付', () => onNavigate(6)),
              _action(context, Icons.fact_check, '对账', () => onNavigate(7)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _action(
    BuildContext context,
    IconData icon,
    String label,
    VoidCallback onTap,
  ) {
    return ActionChip(
      avatar: Icon(icon, size: 18),
      label: Text(label),
      onPressed: onTap,
    );
  }
}
