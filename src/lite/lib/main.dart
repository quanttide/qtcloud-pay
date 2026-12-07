// 量潮钱包（lite）入口：底部两页签——商品（公开）与钱包（登录后看自己的余额与流水）。
// 用户端自服务客户端，账本核心在 qtcloud-pay provider。
// API 基址经 --dart-define 注入（QTCLOUD_PAY_BASE_URL / QTCLOUD_AUTH_BASE_URL，本地联调 = localhost）。

import 'package:flutter/material.dart';

import 'screens/catalog_screen.dart';
import 'screens/login_screen.dart';
import 'screens/wallet_screen.dart';
import 'services/auth_service.dart';

void main() {
  runApp(MainApp(auth: AuthService()));
}

class MainApp extends StatelessWidget {
  const MainApp({super.key, required this.auth});

  final AuthService auth;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '量潮钱包',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
      ),
      home: LiteShell(auth: auth),
    );
  }
}

/// 外壳：商品页（公开，谁都能看价格）+ 钱包页（登录后看自己的余额与流水）。
class LiteShell extends StatefulWidget {
  const LiteShell({super.key, required this.auth});

  final AuthService auth;

  @override
  State<LiteShell> createState() => _LiteShellState();
}

class _LiteShellState extends State<LiteShell> {
  int _index = 0;

  void _openWallet() => setState(() => _index = 1);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: _index,
          children: [
            CatalogScreen(onOpenWallet: _openWallet),
            WalletGate(auth: widget.auth),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.storefront_outlined),
            selectedIcon: Icon(Icons.storefront),
            label: '商品',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: Icon(Icons.account_balance_wallet),
            label: '钱包',
          ),
        ],
      ),
    );
  }
}

/// 钱包闸门：本地有 token 进钱包页，否则先看登录入口（商品页不需要登录）。
class WalletGate extends StatefulWidget {
  const WalletGate({super.key, required this.auth});

  final AuthService auth;

  @override
  State<WalletGate> createState() => _WalletGateState();
}

class _WalletGateState extends State<WalletGate> {
  bool? _hasToken;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final token = await widget.auth.storedToken();
    if (mounted) {
      setState(() => _hasToken = token != null && token.isNotEmpty);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_hasToken == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_hasToken == true) {
      return WalletShell(auth: widget.auth, onLogout: _logout);
    }
    return _LoginPrompt(auth: widget.auth, onSuccess: _login);
  }

  void _login() => setState(() => _hasToken = true);

  void _logout() => setState(() => _hasToken = false);
}

/// 未登录时钱包页签的空态：说明钱包是什么，给一个登录入口。
class _LoginPrompt extends StatelessWidget {
  const _LoginPrompt({required this.auth, required this.onSuccess});

  final AuthService auth;
  final VoidCallback onSuccess;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.account_balance_wallet_outlined, size: 56, color: Colors.grey),
              const SizedBox(height: 12),
              const Text('登录后查看自己的钱包', textAlign: TextAlign.center),
              const SizedBox(height: 4),
              const Text(
                '余额与交易流水只对本人可见；商品与价格不用登录也能看',
                style: TextStyle(color: Colors.grey, fontSize: 12),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => LoginScreen(auth: auth, onSuccess: () {
                      Navigator.of(context).pop();
                      onSuccess();
                    }),
                  ),
                ),
                child: const Text('登录量潮账号'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 主界面：钱包（账号信息属认证域，走 qtcloud-auth lite）。
class WalletShell extends StatelessWidget {
  const WalletShell({super.key, required this.auth, required this.onLogout});

  final AuthService auth;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('钱包'),
        actions: [
          IconButton(
            tooltip: '退出登录',
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await auth.logout();
              onLogout();
            },
          ),
        ],
      ),
      body: WalletScreen(auth: auth),
    );
  }
}
