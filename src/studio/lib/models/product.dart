import 'json_money.dart';

/// 商品目录条目（与服务端 product.Product 契约一致）。
class Product {
  final String id;
  final String name;
  final String scope;
  final int amount; // 分
  final bool active;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const Product({
    required this.id,
    required this.name,
    required this.scope,
    required this.amount,
    required this.active,
    this.createdAt,
    this.updatedAt,
  });

  factory Product.fromJson(Map<String, dynamic> json) => Product(
    id: json['id'] as String,
    name: json['name'] as String? ?? '',
    scope: json['scope'] as String? ?? '',
    amount: parseMoneyCents(json['amount']),
    active: json['active'] as bool? ?? true,
    createdAt: json['created_at'] is String
        ? DateTime.tryParse(json['created_at'] as String)
        : null,
    updatedAt: json['updated_at'] is String
        ? DateTime.tryParse(json['updated_at'] as String)
        : null,
  );
}
