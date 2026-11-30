import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'screens/account_detail_screen.dart';
import 'screens/accounts_screen.dart';
import 'screens/coupon_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/deal_screen.dart';
import 'screens/delivery_screen.dart';
import 'screens/order_list_screen.dart';
import 'screens/order_screen.dart';
import 'screens/recharge_screen.dart';
import 'screens/rule_design_screen.dart';
import 'screens/reconcile_screen.dart';
import 'screens/settings_screen.dart';
import 'services/local_draft_store.dart';
import 'services/pay_api.dart';
import 'services/pay_store.dart';

void main() {
  runApp(const PayStudioApp());
}

/// 量潮支付工作台客户端（qtcloud_pay_studio）。
class PayStudioApp extends StatelessWidget {
  const PayStudioApp({super.key, this.api, this.ruleDesignStore});

  /// 可注入的 API 客户端（测试用）；默认连接 http://localhost:8080。
  final PayApi? api;

  /// 可注入的本地草稿仓（测试用）；默认存 ~/.qtcloud-pay-studio/rule_drafts.json。
  final LocalDraftStore? ruleDesignStore;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<PayApi>.value(value: api ?? PayApi()),
        ChangeNotifierProvider(create: (ctx) => PayStore(ctx.read<PayApi>())),
      ],
      child: MaterialApp(
        title: '量潮支付工作台',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
          useMaterial3: true,
        ),
        home: HomeShell(ruleDesignStore: ruleDesignStore),
      ),
    );
  }
}

/// 应用主框架：左侧导航 + 内容区。
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, this.ruleDesignStore});

  final LocalDraftStore? ruleDesignStore;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  String? _detailAccountId;

  /// 导航项：图标 + 文案；文案同时用作页签与页面标题。
  /// 自绘 ListView 而非 NavigationRail——11 项在矮窗口下可滚动，不溢出。
  static const _destinations =
      <({IconData icon, IconData selectedIcon, String label})>[
        (
          icon: Icons.dashboard_outlined,
          selectedIcon: Icons.dashboard,
          label: '总览',
        ),
        (
          icon: Icons.account_balance_wallet_outlined,
          selectedIcon: Icons.account_balance_wallet,
          label: '账户',
        ),
        (
          icon: Icons.add_card_outlined,
          selectedIcon: Icons.add_card,
          label: '充值登记',
        ),
        (
          icon: Icons.card_giftcard_outlined,
          selectedIcon: Icons.card_giftcard,
          label: '发券',
        ),
        (
          icon: Icons.receipt_long_outlined,
          selectedIcon: Icons.receipt_long,
          label: '订单结算',
        ),
        (
          icon: Icons.fact_check_outlined,
          selectedIcon: Icons.fact_check,
          label: '对账',
        ),
        (
          icon: Icons.settings_outlined,
          selectedIcon: Icons.settings,
          label: '参数配置',
        ),
        (
          icon: Icons.edit_note_outlined,
          selectedIcon: Icons.edit_note,
          label: '规则设计',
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
    setState(() {
      _index = index;
      _detailAccountId = null;
    });
  }

  void _openAccount(String accountId) {
    setState(() => _detailAccountId = accountId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _detailAccountId != null
              ? '账户详情 · $_detailAccountId'
              : '量潮支付工作台 · ${_destinations[_index].label}',
        ),
      ),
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
          Expanded(
            child: _detailAccountId != null
                ? AccountDetailScreen(accountId: _detailAccountId!)
                : _buildPage(_index),
          ),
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
      case 0:
        return DashboardScreen(onNavigate: _navigate);
      case 1:
        return AccountsScreen(onOpenDetail: _openAccount);
      case 2:
        return const RechargeScreen();
      case 3:
        return const CouponScreen();
      case 4:
        return const OrderScreen();
      case 5:
        return ReconcileScreen(onOpenAccount: _openAccount);
      case 6:
        return const SettingsScreen();
      case 7:
        return RuleDesignScreen(store: widget.ruleDesignStore);
      case 8:
        return const DealScreen();
      case 9:
        return const OrderListScreen();
      case 10:
        return const DeliveryScreen();
      default:
        return const SizedBox.shrink();
    }
  }
}
