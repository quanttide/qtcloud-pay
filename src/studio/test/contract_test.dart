import 'package:flutter_test/flutter_test.dart';
import 'package:qtcloud_pay_studio/models/transaction.dart';
import 'package:qtcloud_pay_studio/models/delivery.dart';
import 'package:qtcloud_pay_studio/models/order_record.dart';

/// 订单契约 / 交付记录 / 交易（= 订单 + 交付）的模型测试。
/// 形状对齐 packages/quanttide-pay-toolkit/tests/fixtures/order.json 与
/// data/intention/qtclass/delivery.md。
void main() {
  Map<String, dynamic> orderJson({
    String status = 'created',
    String paymentStatus = '',
    String channel = '',
    String channelTxnId = '',
  }) => {
    'order_id': 'PAY1',
    'account_id': 'acc_1',
    'product_id': 'course-ai-programming',
    'amount': {'amount': 9900, 'currency': 'CNY'},
    'status': status,
    if (paymentStatus.isNotEmpty) 'payment_status': paymentStatus,
    if (channel.isNotEmpty) 'channel': channel,
    if (channelTxnId.isNotEmpty) 'channel_txn_id': channelTxnId,
  };

  group('OrderRecord（订单契约）', () {
    test('待付记录解析并派生状态', () {
      final o = OrderRecord.fromJson(
        orderJson(paymentStatus: 'created', channel: 'wechat'),
      );
      expect(o.amountCents, 9900);
      expect(o.currency, 'CNY');
      expect(o.paid, isFalse);
      expect(o.statusLabel, '待付');
    });

    test('已付记录带渠道与渠道交易号', () {
      final o = OrderRecord.fromJson(
        orderJson(
          status: 'settled',
          paymentStatus: 'succeeded',
          channel: 'wechat',
          channelTxnId: '4200002026120100012345678901',
        ),
      );
      expect(o.paid, isTrue);
      expect(o.refunded, isFalse);
      expect(o.statusLabel, '已付');
      expect(o.channelTxnId, isNotEmpty);
    });

    test('退款经支付状态回写，不改订单状态', () {
      final o = OrderRecord.fromJson(
        orderJson(
          status: 'settled',
          paymentStatus: 'refunded',
          channel: 'wechat',
          channelTxnId: '4200002026120100012345678902',
        ),
      );
      expect(o.status, 'settled');
      expect(o.refunded, isTrue);
      expect(o.statusLabel, '已退款');
    });

    test('未知订单状态必须报错（不兜底）', () {
      expect(
        () => OrderRecord.fromJson(orderJson(status: 'paid')),
        throwsFormatException,
      );
    });

    test('未知支付状态必须报错（不兜底）', () {
      expect(
        () => OrderRecord.fromJson(orderJson(paymentStatus: 'refunded_ok')),
        throwsFormatException,
      );
    });

    test('未知支付渠道必须报错（不兜底）', () {
      expect(
        () => OrderRecord.fromJson(orderJson(channel: 'paypal')),
        throwsFormatException,
      );
    });

    test('已支付订单缺渠道交易号必须拒绝', () {
      expect(
        () => OrderRecord.fromJson(
          orderJson(
            status: 'settled',
            paymentStatus: 'succeeded',
            channel: 'wechat',
          ),
        ),
        throwsFormatException,
      );
    });

    test('必填项缺失必须拒绝', () {
      expect(
        () => OrderRecord.fromJson({
          'order_id': '',
          'account_id': 'acc_1',
          'product_id': 's1',
          'amount': {'amount': 9900, 'currency': 'CNY'},
          'status': 'created',
        }),
        throwsFormatException,
      );
    });
  });

  group('DeliveryRecord（交付记录）', () {
    test('解析与标签', () {
      const d = DeliveryRecord(
        orderId: 'PAY1',
        items: ['大群', '小群'],
        state: 'pending',
      );
      expect(d.label, '待发');
      expect(d.owed, isTrue);
      expect(
        const DeliveryRecord(
          orderId: 'PAY1',
          items: ['大群'],
          state: 'sent',
        ).label,
        '已发',
      );
      expect(
        const DeliveryRecord(
          orderId: 'PAY1',
          items: ['大群'],
          state: 'cancelled',
        ).label,
        '撤销',
      );
    });

    test('未知交付状态必须报错', () {
      expect(
        () => DeliveryRecord.fromJson({
          'order_id': 'PAY1',
          'items': ['大群'],
          'state': 'delivered',
        }),
        throwsFormatException,
      );
    });
  });

  group('Transaction（交易 = 订单 + 交付）', () {
    test('按 order_id 关联；未支付的订单没有交付记录', () {
      final orders = [
        OrderRecord.fromJson(orderJson()), // 未支付
        OrderRecord.fromJson(
          orderJson(
            status: 'settled',
            paymentStatus: 'succeeded',
            channel: 'wechat',
            channelTxnId: '4200002026120100012345678901',
          )..['order_id'] = 'PAY2',
        ),
      ];
      final deliveries = [
        const DeliveryRecord(
          orderId: 'PAY2',
          items: ['大群', '小群'],
          state: 'sent',
        ),
      ];

      final deals = Transaction.join(orders, deliveries);
      expect(deals, hasLength(2));
      expect(deals[0].delivery, isNull); // 钱没到，物不欠
      expect(deals[1].delivery?.items, ['大群', '小群']);
      expect(deals[1].delivery?.label, '已发');
    });

    test('两条记录互不携带对方字段', () {
      final orderJsonMap = orderJson();
      expect(orderJsonMap.containsKey('items'), isFalse);
      expect(orderJsonMap.containsKey('sent_at'), isFalse);
      final deliveryJson = {
        'order_id': 'PAY1',
        'items': ['大群'],
        'state': 'sent',
      };
      expect(deliveryJson.containsKey('amount'), isFalse);
      expect(deliveryJson.containsKey('channel_txn_id'), isFalse);
      expect(DeliveryRecord.fromJson(deliveryJson).orderId, 'PAY1');
    });
  });
}
