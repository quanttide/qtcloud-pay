/// 交付记录（课堂侧）：该给什么、发没发、什么时候发。
///
/// 与订单按 `order_id` 关联，互不携带对方字段（交易 = 订单 + 交付）。
/// 形状见 `data/intention/qtclass/delivery.md`。
class DeliveryRecord {
  final String orderId;
  final List<String> items; // 交付物（如 大群 / 小群）
  final String state; // pending / sent / cancelled
  final String? sentAt; // 发送时间（文本，随载荷）

  const DeliveryRecord({
    required this.orderId,
    required this.items,
    required this.state,
    this.sentAt,
  });

  /// 解析交付记录。未知状态一律拒绝（不兜底）。
  factory DeliveryRecord.fromJson(Map<String, dynamic> json) {
    final state = json['state'] as String;
    if (state != 'pending' && state != 'sent' && state != 'cancelled') {
      throw FormatException('未知交付状态：$state');
    }
    return DeliveryRecord(
      orderId: json['order_id'] as String,
      items: (json['items'] as List).cast<String>(),
      state: state,
      sentAt: json['sent_at'] as String?,
    );
  }

  /// 状态标签：待发 / 已发 / 撤销。
  String get label => switch (state) {
    'pending' => '待发',
    'sent' => '已发',
    'cancelled' => '撤销',
    _ => state,
  };

  /// 已付未发 = 欠账（「付了钱进不了群」在页面上是一行可见记录）。
  bool get owed => state == 'pending';
}
