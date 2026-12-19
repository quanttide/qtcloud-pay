import 'dart:convert';

import 'package:flutter/material.dart';

import '../services/pay_api.dart';
import '../widgets/amount_field.dart';

class PaymentsScreen extends StatefulWidget {
  const PaymentsScreen({super.key, required this.api});

  final PayApi api;

  @override
  State<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends State<PaymentsScreen> {
  final _orderController = TextEditingController();
  final _refundController = TextEditingController();
  final _reasonController = TextEditingController();
  String? _output;
  String? _error;
  bool _loading = false;

  @override
  void dispose() {
    _orderController.dispose();
    _refundController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _run(Future<Object?> Function() action) async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await action();
      if (!mounted) return;
      setState(() {
        _output = const JsonEncoder.withIndent('  ').convert(result);
      });
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _output = null;
          _error = e.statusCode == 401
              ? '登录已过期，请重新登录'
              : (e.statusCode == 403 ? '无权限访问' : e.message);
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = '操作失败：$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final orderId = _orderController.text.trim();
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text('订单与支付', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        TextField(
          controller: _orderController,
          decoration: const InputDecoration(
            labelText: '订单号',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          children: [
            OutlinedButton(
              onPressed: _loading || orderId.isEmpty
                  ? null
                  : () => _run(() => widget.api.getOrder(orderId)),
              child: const Text('查询订单'),
            ),
            FilledButton(
              onPressed: _loading || orderId.isEmpty
                  ? null
                  : () => _run(() => widget.api.getPaymentStatus(orderId)),
              child: const Text('查询支付状态'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _refundController,
          decoration: const InputDecoration(
            labelText: '退款金额（元）',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _reasonController,
          decoration: const InputDecoration(
            labelText: '退款原因',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: _loading || orderId.isEmpty
              ? null
              : () {
                  final cents = AmountField.yuanToCents(_refundController.text);
                  _run(
                    () => widget.api.channelRefund(
                      orderId: orderId,
                      refundAmountYuan: cents / 100,
                      reason: _reasonController.text.trim(),
                    ),
                  );
                },
          child: const Text('发起退款'),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: const TextStyle(color: Colors.red)),
        ],
        if (_loading) ...[
          const SizedBox(height: 12),
          const LinearProgressIndicator(),
        ],
        if (_output != null) ...[
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SelectableText(
                  _output!,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
