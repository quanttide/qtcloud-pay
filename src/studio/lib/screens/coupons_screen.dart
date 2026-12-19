import 'package:flutter/material.dart';

import '../models/coupon.dart';
import '../models/voucher.dart';
import '../services/pay_api.dart';
import '../widgets/amount_field.dart';
import '../widgets/money_text.dart';

class CouponsScreen extends StatefulWidget {
  const CouponsScreen({super.key, required this.api});

  final PayApi api;

  @override
  State<CouponsScreen> createState() => _CouponsScreenState();
}

class _CouponsScreenState extends State<CouponsScreen> {
  final _accountController = TextEditingController();
  final _amountController = TextEditingController();
  final _thresholdController = TextEditingController();
  final _batchController = TextEditingController();
  final _countController = TextEditingController(text: '1');
  String _couponType = 'full_reduction';
  int _count = 1;
  List<Coupon> _coupons = const [];
  List<Voucher> _vouchers = const [];
  String? _error;
  bool _loading = false;

  @override
  void dispose() {
    _accountController.dispose();
    _amountController.dispose();
    _thresholdController.dispose();
    _batchController.dispose();
    _countController.dispose();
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
      if (mounted) {
        setState(() => _error = e.statusCode == 403 ? '无权限执行该操作' : e.message);
      }
    } catch (e) {
      if (mounted) setState(() => _error = '操作失败：$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _load(String accountId) async {
    await _run(() async {
      final coupons = await widget.api.listCoupons(accountId);
      final vouchers = await widget.api.listVouchers(accountId);
      if (mounted) {
        setState(() {
          _coupons = coupons;
          _vouchers = vouchers;
        });
      }
    });
  }

  Future<void> _issueVoucher() async {
    final accountId = _accountController.text.trim();
    final batchNo = _batchController.text.trim();
    if (accountId.isEmpty || batchNo.isEmpty) {
      setState(() => _error = '账户 id 与批次号必填');
      return;
    }
    final cents = _parseAmount(_amountController.text);
    if (cents == null || cents <= 0) {
      setState(() => _error = '请输入正确的面值金额');
      return;
    }
    await _run(() async {
      await widget.api.issueVouchers(
        accountId,
        amount: cents,
        scope: 'all',
        expiresAt: DateTime.now().add(const Duration(days: 30)),
        count: _count,
        batchNo: batchNo,
      );
      if (mounted) await _load(accountId);
    });
  }

  Future<void> _issueCoupon() async {
    final accountId = _accountController.text.trim();
    final batchNo = _batchController.text.trim();
    if (accountId.isEmpty || batchNo.isEmpty) {
      setState(() => _error = '账户 id 与批次号必填');
      return;
    }
    await _run(() async {
      if (_couponType == 'discount') {
        final rate = (double.tryParse(_amountController.text.trim()) ?? 0) * 100;
        if (rate <= 0 || rate >= 100) {
          setState(() => _error = '折扣券请填写折扣率（如 0.9 表示 9 折）');
          return;
        }
        await widget.api.issueCoupons(
          accountId,
          type: 'discount',
          rate: rate.round(),
          scope: 'all',
          expiresAt: DateTime.now().add(const Duration(days: 30)),
          count: _count,
          batchNo: batchNo,
        );
      } else {
        final threshold = _parseAmount(_thresholdController.text);
        final amount = _parseAmount(_amountController.text);
        if (threshold == null || amount == null || threshold <= 0 || amount <= 0) {
          setState(() => _error = '满减券需填写门槛与减额');
          return;
        }
        await widget.api.issueCoupons(
          accountId,
          type: 'full_reduction',
          threshold: threshold,
          amount: amount,
          scope: 'all',
          expiresAt: DateTime.now().add(const Duration(days: 30)),
          count: _count,
          batchNo: batchNo,
        );
      }
      if (mounted) await _load(accountId);
    });
  }

  int? _parseAmount(String text) {
    try {
      return AmountField.yuanToCents(text);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text('券与代金券', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        TextField(
          controller: _accountController,
          decoration: const InputDecoration(
            labelText: '账户 id',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: _loading ? null : () => _load(_accountController.text.trim()),
          child: const Text('查询券'),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            DropdownButton<String>(
              value: _couponType,
              onChanged: (v) => setState(() => _couponType = v ?? 'full_reduction'),
              items: const [
                DropdownMenuItem(value: 'full_reduction', child: Text('满减券')),
                DropdownMenuItem(value: 'discount', child: Text('折扣券')),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _amountController,
                decoration: InputDecoration(
                  labelText: _couponType == 'discount' ? '折扣率（如 0.9）' : '减额 / 代金券面值（元）',
                  border: const OutlineInputBorder(),
                ),
              ),
            ),
          ],
        ),
        if (_couponType == 'full_reduction') ...[
          const SizedBox(height: 8),
          TextField(
            controller: _thresholdController,
            decoration: const InputDecoration(
              labelText: '满减门槛（元）',
              border: OutlineInputBorder(),
            ),
          ),
        ],
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _batchController,
                decoration: const InputDecoration(
                  labelText: '批次号（幂等键）',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: 96,
              child: TextField(
                controller: _countController,
                keyboardType: TextInputType.number,
                onChanged: (v) => _count = int.tryParse(v) ?? 1,
                decoration: const InputDecoration(
                  labelText: '张数',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          children: [
            FilledButton(
              onPressed: _loading ? null : _issueCoupon,
              child: Text('发放${_couponType == 'discount' ? '折扣券' : '满减券'}'),
            ),
            OutlinedButton(
              onPressed: _loading ? null : _issueVoucher,
              child: const Text('发代金券'),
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
        const SizedBox(height: 16),
        Text('优惠券（${_coupons.length} 张）',
            style: Theme.of(context).textTheme.titleMedium),
        Card(
          child: Column(
            children: [
              for (final c in _coupons)
                ListTile(
                  title: Text('#${c.id} ${CouponType.label(c.type)} · ${c.paramLabel}'),
                  subtitle: Text('范围 ${c.scope} · 状态 ${VoucherStatus.label(c.status)}'),
                ),
              if (_coupons.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('暂无优惠券'),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text('代金券（${_vouchers.length} 张）',
            style: Theme.of(context).textTheme.titleMedium),
        Card(
          child: Column(
            children: [
              for (final v in _vouchers)
                ListTile(
                  title: Row(
                    children: [
                      Text('#${v.id} 面值 ¥'),
                      MoneyText(v.amount),
                    ],
                  ),
                  subtitle: Text('范围 ${v.scope} · 状态 ${VoucherStatus.label(v.status)}'),
                ),
              if (_vouchers.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('暂无代金券'),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
