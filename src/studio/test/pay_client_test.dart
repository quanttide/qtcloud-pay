import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:qtcloud_pay_studio/pages/login_page.dart';
import 'package:qtcloud_pay_studio/services/pay_api.dart';
import 'package:qtcloud_pay_studio/services/pay_auth.dart';

void main() {
  test('PayApi 请求携带 Bearer 并解析 Money 账户', () async {
    late http.Request captured;
    final api = PayApi(
      client: MockClient((req) async {
        captured = req;
        return http.Response(
          jsonEncode({
            'id': 'acc_1',
            'customer_id': 'u1',
            'balance': {'amount': 12345, 'currency': 'CNY'},
            'created_at': '2026-12-19T00:00:00Z',
            'updated_at': '2026-12-19T00:00:00Z',
          }),
          200,
        );
      }),
      baseUrl: 'http://pay.local',
      token: 'jwt-token',
    );
    final account = await api.ensureAccountByCustomer('u1');
    expect(captured.headers['Authorization'], 'Bearer jwt-token');
    expect(captured.url.path, '/customers/u1/account');
    expect(account.balance, 12345);
  });

  test('发代金券请求体使用 Money 对象', () async {
    late http.Request captured;
    final api = PayApi(
      client: MockClient((req) async {
        captured = req;
        return http.Response(
          jsonEncode({'account_id': 'acc_1', 'batch_no': 'b1', 'count': 1}),
          200,
        );
      }),
      baseUrl: 'http://pay.local',
      token: 'jwt',
    );
    await api.issueVouchers(
      'acc_1',
      amount: 10000,
      scope: 'all',
      expiresAt: DateTime.utc(2026, 12, 31),
      count: 1,
      batchNo: 'b1',
    );
    final body = jsonDecode(captured.body) as Map<String, dynamic>;
    expect(captured.url.path, '/accounts/acc_1/vouchers');
    expect(captured.headers['Authorization'], 'Bearer jwt');
    expect(body['amount'], {'amount': 10000, 'currency': 'CNY'});
    expect(body['batch_no'], 'b1');
  });

  test('对账一致性解析可选 Money 差异', () async {
    final api = PayApi(
      client: MockClient(
        (_) async => http.Response(
          jsonEncode({
            'discrepancies': [
              {
                'kind': 'balance_mismatch',
                'account_id': 'acc_1',
                'balance': {'amount': 100, 'currency': 'CNY'},
                'expected': {'amount': 90, 'currency': 'CNY'},
                'reason': 'diff',
              },
            ],
          }),
          200,
        ),
      ),
      baseUrl: 'http://pay.local',
      token: 'jwt',
    );
    final rows = await api.checkConsistency();
    expect(rows, hasLength(1));
    expect(rows.single.accountId, 'acc_1');
    expect(rows.single.balance, 100);
    expect(rows.single.expected, 90);
  });

  test('渠道退款请求体', () async {
    late http.Request captured;
    final api = PayApi(
      client: MockClient((req) async {
        captured = req;
        return http.Response(jsonEncode({'refund_id': 'r1', 'status': 'success'}), 200);
      }),
      baseUrl: 'http://pay.local',
      token: 'jwt',
    );
    await api.channelRefund(
      orderId: 'o1',
      refundAmountYuan: 12.5,
      reason: 'test',
    );
    final body = jsonDecode(captured.body) as Map<String, dynamic>;
    expect(captured.url.path, '/refund');
    expect(body['order_id'], 'o1');
    expect(body['refund_amount'], 12.5);
  });

  test('商品目录接口：列表与 PUT 定价', () async {
    late http.Request captured;
    final api = PayApi(
      client: MockClient((req) async {
        captured = req;
        if (req.method == 'PUT') {
          return http.Response.bytes(
            utf8.encode(jsonEncode({
              'id': 'lesson:c1:l1',
              'name': '第一课',
              'scope': 'course',
              'amount': {'amount': 10000, 'currency': 'CNY'},
              'active': true,
            })),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        return http.Response.bytes(
          utf8.encode(jsonEncode({
            'products': [
              {
                'id': 'lesson:c1:l1',
                'name': '第一课',
                'scope': 'course',
                'amount': {'amount': 10000, 'currency': 'CNY'},
                'active': true,
              },
            ],
          })),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
      baseUrl: 'http://pay.local',
      token: 'jwt',
    );
    final list = await api.listProducts();
    expect(list.single.amount, 10000);
    final saved = await api.upsertProduct(
      id: 'lesson:c1:l1',
      name: '第一课',
      scope: 'course',
      amount: 10000,
    );
    expect(saved.id, 'lesson:c1:l1');
    expect(captured.method, 'PUT');
    expect(captured.url.path, '/products/lesson%3Ac1%3Al1');
    final body = jsonDecode(captured.body) as Map<String, dynamic>;
    expect(body['amount'], {'amount': 10000, 'currency': 'CNY'});
    expect(body['scope'], 'course');
  });

  test('HttpPayAuthApi 登录成功与失败', () async {
    final ok = HttpPayAuthApi(
      client: MockClient(
        (_) async => http.Response(
          jsonEncode({'access_token': 'jwt'}),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        ),
      ),
      baseUrl: 'http://auth.local',
    );
    expect(await ok.login(username: 'admin', password: 'secret'), 'jwt');

    final bad = HttpPayAuthApi(
      client: MockClient(
        (_) async => http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'error': 'invalid_grant',
              'error_description': '账号或密码错误',
            }),
          ),
          400,
          headers: {'content-type': 'application/json; charset=utf-8'},
        ),
      ),
      baseUrl: 'http://auth.local',
    );
    await expectLater(
      bad.login(username: 'admin', password: 'bad'),
      throwsA(isA<PayAuthException>().having((e) => e.message, 'message', '账号或密码错误')),
    );
  });

  testWidgets('登录页提交后回调 token', (tester) async {
    String? token;
    await tester.pumpWidget(
      MaterialApp(
        home: LoginPage(
          auth: _FakeAuth(),
          onLoggedIn: (value) => token = value,
        ),
      ),
    );
    await tester.enterText(find.byType(TextField).first, 'admin');
    await tester.enterText(find.byType(TextField).last, 'secret');
    await tester.tap(find.text('登录'));
    await tester.pumpAndSettle();
    expect(token, 'token-1');
  });
}

class _FakeAuth implements PayAuthApi {
  @override
  Future<String> login({required String username, required String password}) async {
    return 'token-1';
  }
}
