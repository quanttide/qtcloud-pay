import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../models/delivery.dart';
import '../models/order_record.dart';

/// 契约静态载荷：页面只认模型形状，数据源当前为 `assets/contract/`；
/// provider 接通后换数据源，页面不动（与 qtclass lite 同一做法）。
class ContractStore {
  const ContractStore();

  static const ordersAsset = 'assets/contract/orders.json';
  static const deliveriesAsset = 'assets/contract/deliveries.json';

  /// 订单（钱）：读标准库契约 fixtures 的合法记录段。
  Future<List<OrderRecord>> loadOrders() async {
    final raw = await rootBundle.loadString(ordersAsset);
    final data = jsonDecode(raw) as Map<String, dynamic>;
    return [
      for (final entry in (data['record_valid'] as List))
        OrderRecord.fromJson(
          jsonDecode((entry as Map<String, dynamic>)['json'] as String)
              as Map<String, dynamic>,
        ),
    ];
  }

  /// 交付（物）：交付记录集，按 order_id 与订单关联。
  Future<List<DeliveryRecord>> loadDeliveries() async {
    final raw = await rootBundle.loadString(deliveriesAsset);
    final data = jsonDecode(raw) as Map<String, dynamic>;
    return [
      for (final entry in (data['deliveries'] as List))
        DeliveryRecord.fromJson(entry as Map<String, dynamic>),
    ];
  }
}
