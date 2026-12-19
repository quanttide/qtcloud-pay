import 'dart:convert';

import 'package:flutter/material.dart';

import '../models/reconciliation.dart';
import '../services/pay_api.dart';
import '../widgets/reconcile_diff_table.dart';

class ReconcileScreen extends StatefulWidget {
  const ReconcileScreen({super.key, required this.api});

  final PayApi api;

  @override
  State<ReconcileScreen> createState() => _ReconcileScreenState();
}

class _ReconcileScreenState extends State<ReconcileScreen> {
  final _csvController = TextEditingController();
  List<Discrepancy>? _discrepancies;
  String? _bankOutput;
  String? _error;
  bool _loading = false;

  @override
  void dispose() {
    _csvController.dispose();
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
      if (mounted) setState(() => _error = e.statusCode == 403 ? '无权限访问' : e.message);
    } catch (e) {
      if (mounted) setState(() => _error = '操作失败：$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _checkConsistency() async {
    await _run(() async {
      final rows = await widget.api.checkConsistency();
      if (mounted) setState(() => _discrepancies = rows);
    });
  }

  Future<void> _runBank() async {
    final csv = _csvController.text;
    if (csv.trim().isEmpty) {
      setState(() => _error = '请输入银行流水 CSV');
      return;
    }
    await _run(() async {
      final result = await widget.api.reconcileBankRaw(csv);
      if (mounted) {
        setState(() {
          _bankOutput = const JsonEncoder.withIndent('  ').convert(result);
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text('对账', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: _loading ? null : _checkConsistency,
          child: const Text('一致性检查'),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: const TextStyle(color: Colors.red)),
        ],
        if (_loading) ...[
          const SizedBox(height: 12),
          const LinearProgressIndicator(),
        ],
        if (_discrepancies != null) ...[
          const SizedBox(height: 12),
          ReconcileDiffTable(discrepancies: _discrepancies!),
        ],
        const SizedBox(height: 20),
        Text('银行流水核对（CSV 文本，首行表头 date,amount,remark）',
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        TextField(
          controller: _csvController,
          maxLines: 5,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            hintText: 'date,amount,remark\n2026-08-02,100.00,对公打款',
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: _loading ? null : _runBank,
          child: const Text('提交银行流水'),
        ),
        if (_bankOutput != null) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SelectableText(
                  _bankOutput!,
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
