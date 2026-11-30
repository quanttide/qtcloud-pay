/// 订单记录契约（支付侧）：谁、买什么、多少钱、什么状态、哪个渠道。
///
/// JSON 形状与标准库 `packages/quanttide-pay-toolkit/tests/fixtures/order.json`
/// 一致（契约唯一权威）。交付不在本契约里——交易 = 订单 + 交付，各管各的字段。
class OrderRecord {
  final String orderId; // 商户订单号（幂等键）
  final String accountId; // 付款账户
  final String productId; // 订单单位：一个服务或一个组合
  final int amountCents; // 金额（分）
  final String currency; // ISO 4217 币种
  final String status; // created / settled（结算生命周期）
  final String paymentStatus; // 支付状态回写，未支付为空
  final String channel; // wechat / alipay，未指定为空
  final String channelTxnId; // 渠道交易号，回调回写；未支付为空

  const OrderRecord({
    required this.orderId,
    required this.accountId,
    required this.productId,
    required this.amountCents,
    required this.currency,
    required this.status,
    this.paymentStatus = '',
    this.channel = '',
    this.channelTxnId = '',
  });

  /// 解析契约记录。必填项缺失与未知订单状态 / 支付状态 / 渠道一律拒绝（不兜底）。
  factory OrderRecord.fromJson(Map<String, dynamic> json) {
    final orderId = json['order_id'] as String;
    if (orderId.isEmpty) throw const FormatException('order_id 必填（幂等键）');
    final accountId = json['account_id'] as String;
    if (accountId.isEmpty) throw const FormatException('account_id 必填（谁付钱）');
    final productId = json['product_id'] as String;
    if (productId.isEmpty) {
      throw const FormatException('product_id 必填（订单单位是服务或组合）');
    }
    final amount = json['amount'] as Map<String, dynamic>;
    final status = json['status'] as String;
    if (status != 'created' && status != 'settled') {
      throw FormatException('未知订单状态：$status');
    }
    final paymentStatus = (json['payment_status'] as String?) ?? '';
    const paymentKnown = {
      '',
      'created',
      'paying',
      'succeeded',
      'failed',
      'closed',
      'refunding',
      'refunded',
    };
    if (!paymentKnown.contains(paymentStatus)) {
      throw FormatException('未知支付状态：$paymentStatus');
    }
    final channel = (json['channel'] as String?) ?? '';
    if (channel.isNotEmpty && channel != 'wechat' && channel != 'alipay') {
      throw FormatException('未知支付渠道：$channel');
    }
    final channelTxnId = (json['channel_txn_id'] as String?) ?? '';
    if ((paymentStatus == 'succeeded' || paymentStatus == 'refunded') &&
        (channel.isEmpty || channelTxnId.isEmpty)) {
      throw FormatException('已支付订单必须有渠道与渠道交易号');
    }
    return OrderRecord(
      orderId: orderId,
      accountId: accountId,
      productId: productId,
      amountCents: amount['amount'] as int,
      currency: (amount['currency'] as String?) ?? '',
      status: status,
      paymentStatus: paymentStatus,
      channel: channel,
      channelTxnId: channelTxnId,
    );
  }

  /// 已支付（结算完成）。
  bool get paid => status == 'settled';

  /// 已退款。
  bool get refunded => paymentStatus == 'refunded';

  /// 状态标签：待付 / 已付 / 已退款——由契约状态派生，不新造状态值。
  String get statusLabel => switch ((status, paymentStatus)) {
    (_, 'refunded') => '已退款',
    ('settled', _) => '已付',
    _ => '待付',
  };
}
