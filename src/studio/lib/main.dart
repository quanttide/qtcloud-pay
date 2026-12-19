import 'package:flutter/material.dart';

import 'pages/login_page.dart';
import 'screens/accounts_screen.dart';
import 'screens/coupons_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/delivery_screen.dart';
import 'screens/order_list_screen.dart';
import 'screens/payments_screen.dart';
import 'screens/products_screen.dart';
import 'screens/reconcile_screen.dart';
import 'screens/transaction_screen.dart';
import 'services/pay_api.dart';
import 'services/pay_auth.dart';

void main() {
  runApp(const PayStudioApp());
}

/// 量潮支付工作台客户端（qtcloud_pay_studio）。
class PayStudioApp extends StatefulWidget {
  const PayStudioApp({super.key, this.token, this.authApi, this.payApi});

  /// 初始访问令牌（测试/嵌入注入）；为空时先展示登录页。
  final String? token;
  final PayAuthApi? authApi;
  final PayApi? payApi;

  @override
  State<PayStudioApp> createState() => _PayStudioAppState();
}

class _PayStudioAppState extends State<PayStudioApp> {
  String? _token;
  late final PayAuthApi _authApi = widget.authApi ?? HttpPayAuthApi();
  late final PayApi _payApi =
      widget.payApi ?? PayApi(tokenProvider: () => _token);

  @override
  void initState() {
    super.initState();
    _token = widget.token;
  }

  void _loggedIn(String token) => setState(() => _token = token);
  void _logout() => setState(() => _token = null);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '量潮支付工作台',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: _token == null
          ? LoginPage(auth: _authApi, onLoggedIn: _loggedIn)
          : HomeShell(api: _payApi, onLogout: _logout),
    );
  }
}

/// 应用主框架：左侧导航 + 内容区。
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.api, required this.onLogout});

  final PayApi api;
  final VoidCallback onLogout;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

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
        (
          icon: Icons.account_balance_wallet_outlined,
          selectedIcon: Icons.account_balance_wallet,
          label: '账户',
        ),
        (
          icon: Icons.confirmation_number_outlined,
          selectedIcon: Icons.confirmation_number,
          label: '券',
        ),
        (
          icon: Icons.payments_outlined,
          selectedIcon: Icons.payments,
          label: '支付',
        ),
        (
          icon: Icons.fact_check_outlined,
          selectedIcon: Icons.fact_check,
          label: '对账',
        ),
        (
          icon: Icons.inventory_2_outlined,
          selectedIcon: Icons.inventory_2,
          label: '商品',
        ),
      ];

  void _navigate(int index) {
    setState(() => _index = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('量潮支付工作台 · ${_destinations[_index].label}'),
        actions: [
          TextButton.icon(
            onPressed: widget.onLogout,
            icon: const Icon(Icons.logout, size: 18),
            label: const Text('退出登录'),
          ),
        ],
      ),
      body: Row(
        children: [
          SizedBox(
            width: 140,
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
      case 4:
        return AccountsScreen(api: widget.api);
      case 5:
        return CouponsScreen(api: widget.api);
      case 6:
        return PaymentsScreen(api: widget.api);
      case 7:
        return ReconcileScreen(api: widget.api);
      case 8:
        return ProductsScreen(api: widget.api);
      default:
        return DashboardScreen(onNavigate: _navigate);
    }
  }
}
