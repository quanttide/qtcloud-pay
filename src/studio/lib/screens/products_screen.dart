import 'package:flutter/material.dart';

import '../models/product.dart';
import '../services/pay_api.dart';
import '../widgets/amount_field.dart';
import '../widgets/money_text.dart';

/// 商品目录页：维护课堂/数据/云服务的权威定价。
class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key, required this.api});

  final PayApi api;

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final _idController = TextEditingController();
  final _nameController = TextEditingController();
  final _amountController = TextEditingController();
  String _scope = 'course';
  List<Product> _products = const [];
  String? _error;
  bool _loading = false;

  @override
  void dispose() {
    _idController.dispose();
    _nameController.dispose();
    _amountController.dispose();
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
      if (mounted) setState(() => _error = e.statusCode == 403 ? '无权限执行该操作' : e.message);
    } catch (e) {
      if (mounted) setState(() => _error = '操作失败：$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _load() async {
    await _run(() async {
      final rows = await widget.api.listProducts();
      if (mounted) setState(() => _products = rows);
    });
  }

  Future<void> _save() async {
    final id = _idController.text.trim();
    if (id.isEmpty) {
      setState(() => _error = '商品 id 必填');
      return;
    }
    final cents = _parseAmount(_amountController.text);
    if (cents == null || cents <= 0) {
      setState(() => _error = '请输入正确的价格（元）');
      return;
    }
    await _run(() async {
      await widget.api.upsertProduct(
        id: id,
        name: _nameController.text.trim(),
        scope: _scope,
        amount: cents,
      );
      if (mounted) await _load();
    });
  }

  int? _parseAmount(String text) {
    try {
      return AmountField.yuanToCents(text.trim());
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text('商品与定价', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        TextField(
          controller: _idController,
          decoration: const InputDecoration(
            labelText: '商品 id（如 lesson:course:lesson）',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: '名称（可选）',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: 12),
            DropdownButton<String>(
              value: _scope,
              onChanged: (v) => setState(() => _scope = v ?? 'course'),
              items: const [
                DropdownMenuItem(value: 'course', child: Text('课程 course')),
                DropdownMenuItem(value: 'data', child: Text('数据 data')),
                DropdownMenuItem(value: 'cloud', child: Text('云服务 cloud')),
                DropdownMenuItem(value: 'all', child: Text('全场 all')),
              ],
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _amountController,
          decoration: const InputDecoration(
            labelText: '价格（元）',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          children: [
            FilledButton(
              onPressed: _loading ? null : _save,
              child: const Text('保存商品'),
            ),
            OutlinedButton(
              onPressed: _loading ? null : _load,
              child: const Text('刷新列表'),
            ),
          ],
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: const TextStyle(color: Colors.red)),
        ],
        const SizedBox(height: 16),
        Text('商品目录（${_products.length} 条）',
            style: Theme.of(context).textTheme.titleMedium),
        Card(
          child: Column(
            children: [
              for (final p in _products)
                ListTile(
                  title: Text('${p.id}${p.name.isEmpty ? '' : ' · ${p.name}'}'),
                  subtitle: Text('范围 ${p.scope} · ${p.active ? '启用' : '停用'}'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('¥'),
                      MoneyText(p.amount),
                    ],
                  ),
                ),
              if (_products.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('暂无商品'),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
