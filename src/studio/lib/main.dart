import 'package:flutter/material.dart';

import 'screens/dashboard_screen.dart';
import 'screens/delivery_screen.dart';
import 'screens/order_list_screen.dart';
import 'screens/transaction_screen.dart';

void main() {
  runApp(const PayStudioApp());
}

/// 量潮支付工作台客户端（qtcloud_pay_studio）：首页 + 交易 / 订单 / 交付。
class PayStudioApp extends StatelessWidget {
  const PayStudioApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '量潮支付工作台',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: const HomeShell(),
    );
  }
}

/// 应用主框架：左侧导航 + 内容区。
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  /// 导航项：图标 + 文案；文案同时用作页签与页面标题。
  static const _destinations =
      <({IconData icon, IconData selectedIcon, String label})>[
        (
          icon: Icons.dashboard_outlined,
          selectedIcon: Icons.dashboard,
          label: '总览',
        ),
        (
          icon: Icons.handshake_outlined,
          selectedIcon: Icons.handshake,
          label: '交易',
        ),
        (
          icon: Icons.receipt_outlined,
          selectedIcon: Icons.receipt,
          label: '订单',
        ),
        (icon: Icons.outbox_outlined, selectedIcon: Icons.outbox, label: '交付'),
      ];

  void _navigate(int index) {
    setState(() => _index = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('量潮支付工作台 · ${_destinations[_index].label}')),
      body: Row(
        children: [
          SizedBox(
            width: 120,
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                for (var i = 0; i < _destinations.length; i++) _navItem(i),
              ],
            ),
          ),
          const VerticalDivider(width: 1),
          Expanded(child: _buildPage(_index)),
        ],
      ),
    );
  }

  /// 单个导航项（选中态：主色底 + 主色图标）。
  Widget _navItem(int i) {
    final d = _destinations[i];
    final selected = _index == i;
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: selected ? scheme.primaryContainer : Colors.transparent,
      child: InkWell(
        onTap: () => _navigate(i),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          child: Row(
            children: [
              Icon(
                selected ? d.selectedIcon : d.icon,
                size: 20,
                color: selected ? scheme.primary : scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  d.label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    color: selected ? scheme.primary : scheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPage(int index) {
    switch (index) {
      case 1:
        return const TransactionScreen();
      case 2:
        return const OrderListScreen();
      case 3:
        return const DeliveryScreen();
      default:
        return DashboardScreen(onNavigate: _navigate);
    }
  }
}
