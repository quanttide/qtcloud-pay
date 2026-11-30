import 'delivery.dart';
import 'order_record.dart';

/// 一笔交易 = 订单（钱）+ 交付（物），按 `order_id` 关联。
///
/// 两条记录各自独立：订单里没有群链接与交付状态，交付记录里没有金额与渠道。
class Transaction {
  final OrderRecord order;
  final DeliveryRecord? delivery; // 未支付的订单没有交付记录（钱没到，物不欠）

  const Transaction({required this.order, this.delivery});

  /// 把两张表按 order_id 关联成交易视图；交付缺省为 null。
  static List<Transaction> join(
    List<OrderRecord> orders,
    List<DeliveryRecord> deliveries,
  ) {
    final byOrder = {for (final d in deliveries) d.orderId: d};
    return [
      for (final o in orders)
        Transaction(order: o, delivery: byOrder[o.orderId]),
    ];
  }
}
