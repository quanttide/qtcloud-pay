import 'package:flutter/material.dart';

import '../models/account.dart';
import '../models/ledger_entry.dart';
import '../services/pay_api.dart';
import '../widgets/money_text.dart';

class AccountsScreen extends StatefulWidget {
  const AccountsScreen({super.key, required this.api});

  final PayApi api;

  @override
  State<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends State<AccountsScreen> {
  final _customerController = TextEditingController();
  final _accountController = TextEditingController();
  Account? _account;
  List<LedgerEntry> _transactions = const [];
  String? _error;
  bool _loading = false;

  @override
  void dispose() {
    _customerController.dispose();
    _accountController.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await action();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = _message(e));
    } catch (e) {
      if (mounted) setState(() => _error = '操作失败：$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _message(ApiException e) {
    if (e.statusCode == 401) return '登录已过期，请重新登录';
    if (e.statusCode == 403) return '无权限访问该操作';
    return e.message;
  }

  Future<void> _ensureAccount() async {
    final customerId = _customerController.text.trim();
    if (customerId.isEmpty) {
      setState(() => _error = '请输入 customer_id');
      return;
    }
    await _run(() async {
      final account = await widget.api.ensureAccountByCustomer(customerId);
      if (!mounted) return;
      setState(() {
        _account = account;
        _accountController.text = account.id;
      });
      final txns = await widget.api.listTransactions(account.id);
      if (mounted) setState(() => _transactions = txns);
    });
  }

  Future<void> _loadAccount() async {
    final accountId = _accountController.text.trim();
    if (accountId.isEmpty) {
      setState(() => _error = '请输入账户 id');
      return;
    }
    await _run(() async {
      final account = await widget.api.getAccount(accountId);
      if (!mounted) return;
      setState(() => _account = account);
      final txns = await widget.api.listTransactions(accountId);
      if (mounted) setState(() => _transactions = txns);
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text('账户与钱包', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        TextField(
          controller: _customerController,
          decoration: const InputDecoration(
            labelText: 'customer_id（身份云 sub）',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            FilledButton(
              onPressed: _loading ? null : _ensureAccount,
              child: const Text('查建账户'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _accountController,
          decoration: const InputDecoration(
            labelText: '账户 id',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            OutlinedButton(
              onPressed: _loading ? null : _loadAccount,
              child: const Text('查询账户与流水'),
            ),
          ],
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: const TextStyle(color: Colors.red)),
        ],
        if (_loading) ...[
          const SizedBox(height: 12),
          const LinearProgressIndicator(),
        ],
        if (_account != null) ...[
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('账户 ${_account!.id}', style: const TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text('客户：${_account!.customerId}'),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Text('余额：¥'),
                      MoneyText(_account!.balance),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text('交易流水（${_transactions.length} 笔）',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Card(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: const [
                  DataColumn(label: Text('类型')),
                  DataColumn(label: Text('金额(分)')),
                  DataColumn(label: Text('余额后(分)')),
                  DataColumn(label: Text('订单')),
                  DataColumn(label: Text('时间')),
                ],
                rows: [
                  for (final t in _transactions)
                    DataRow(
                      cells: [
                        DataCell(Text(t.type)),
                        DataCell(Text('${t.amount}')),
                        DataCell(Text('${t.balanceAfter}')),
                        DataCell(Text(t.orderId ?? '—')),
                        DataCell(Text(t.createdAt.toIso8601String())),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
