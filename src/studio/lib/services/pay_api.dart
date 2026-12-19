import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/account.dart';
import '../models/coupon.dart';
import '../models/order.dart';
import '../models/pricing_rule_set.dart';
import '../models/product.dart';
import '../models/reconciliation.dart';
import '../models/ledger_entry.dart';
import '../models/voucher.dart';

/// API 调用异常。message 取服务端 `{"error": "..."}` 或 HTTP 状态文本。
class ApiException implements Exception {
  final int statusCode;
  final String message;

  const ApiException(this.statusCode, this.message);

  @override
  String toString() => 'ApiException($statusCode): $message';
}

/// 发券结果（POST /accounts/{id}/coupons 与 /vouchers 的响应）。
class IssueResult {
  final String accountId; // json: account_id
  final String batchNo; // json: batch_no
  final int count;

  const IssueResult({
    required this.accountId,
    required this.batchNo,
    required this.count,
  });

  factory IssueResult.fromJson(Map<String, dynamic> json) => IssueResult(
    accountId: json['account_id'] as String,
    batchNo: json['batch_no'] as String,
    count: json['count'] as int,
  );
}

/// 充值登记结果（POST /accounts/{id}/recharges 的响应）。
class RechargeResult {
  final String accountId; // json: account_id

  const RechargeResult({required this.accountId});

  factory RechargeResult.fromJson(Map<String, dynamic> json) =>
      RechargeResult(accountId: json['account_id'] as String);
}

/// 账本 API 客户端。封装全部 v0.1.0 端点，页面只依赖本文件，不直接拼 URL。
///
/// 约定（见 doc/conventions.md）：
/// - 金额一律整数分
/// - 错误响应统一 `{"error": "..."}`，按状态码抛 [ApiException]
/// - 列表响应统一包装 `{"account_id", "transactions|coupons|vouchers"}`
class PayApi {
  PayApi({
    http.Client? client,
    String? baseUrl,
    this.token,
    this.tokenProvider,
  }) : _client = client ?? http.Client(),
       baseUrl =
           baseUrl ??
           const String.fromEnvironment(
             'QTCLOUD_PAY_API_BASE',
             defaultValue: 'http://localhost:8080',
           );

  final http.Client _client;
  final String baseUrl;
  final String? token;
  final String? Function()? tokenProvider;

  String? get _token => tokenProvider?.call() ?? token;

  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('$baseUrl$path').replace(queryParameters: query);

  Map<String, String> _headers({bool json = false}) {
    final headers = <String, String>{};
    final current = _token;
    if (current != null && current.isNotEmpty) {
      headers['Authorization'] = 'Bearer $current';
    }
    if (json) headers['Content-Type'] = 'application/json';
    return headers;
  }

  /// 发送请求并统一处理响应与错误。
  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Object? body,
    Map<String, String>? query,
  }) async {
    final uri = _uri(path, query);
    late http.Response resp;
    try {
      resp = switch (method) {
        'GET' => await _client.get(uri, headers: _headers()),
        'POST' => await _client.post(
          uri,
          headers: _headers(json: true),
          body: jsonEncode(body ?? {}),
        ),
        'PUT' => await _client.put(
          uri,
          headers: _headers(json: true),
          body: jsonEncode(body ?? {}),
        ),
        _ => throw ArgumentError('unsupported method: $method'),
      };
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(0, '无法连接服务端：$e');
    }

    final text = resp.body.isEmpty ? '{}' : resp.body;
    Map<String, dynamic> data;
    try {
      data = jsonDecode(text) as Map<String, dynamic>;
    } catch (_) {
      throw ApiException(resp.statusCode, '响应不是 JSON：$text');
    }

    if (resp.statusCode >= 400) {
      throw ApiException(
        resp.statusCode,
        (data['error'] as String?) ?? 'HTTP ${resp.statusCode}',
      );
    }
    return data;
  }

  // ---------- 账户与余额（M1） ----------

  /// POST /accounts 创建账户。
  Future<Account> createAccount(String customerId) async {
    final data = await _request(
      'POST',
      '/accounts',
      body: {'customer_id': customerId},
    );
    return Account.fromJson(data);
  }

  /// POST /customers/{customer_id}/account 幂等查建账户。
  Future<Account> ensureAccountByCustomer(String customerId) async {
    final data = await _request(
      'POST',
      '/customers/${Uri.encodeComponent(customerId)}/account',
      body: const {},
    );
    return Account.fromJson(data);
  }

  /// GET /accounts/{id} 账户与余额。
  Future<Account> getAccount(String accountId) async {
    final data = await _request('GET', '/accounts/$accountId');
    return Account.fromJson(data);
  }

  /// GET /customers/{customer_id}/account 按客户查账户。
  Future<Account> getAccountByCustomer(String customerId) async {
    final data = await _request(
      'GET',
      '/customers/${Uri.encodeComponent(customerId)}/account',
    );
    return Account.fromJson(data);
  }

  /// POST /accounts/{id}/recharges 充值登记（对公打款入账，幂等键 = voucherNo）。
  Future<RechargeResult> recharge(
    String accountId, {
    required int amount, // 分
    required String voucherNo,
    String? note,
  }) async {
    final data = await _request(
      'POST',
      '/accounts/$accountId/recharges',
      body: {'amount': amount, 'voucher_no': voucherNo, 'note': note},
    );
    return RechargeResult.fromJson(data);
  }

  /// GET /accounts/{id}/transactions 交易流水（分页倒序）。
  Future<List<LedgerEntry>> listTransactions(
    String accountId, {
    int limit = 20,
    int offset = 0,
  }) async {
    final data = await _request(
      'GET',
      '/accounts/$accountId/transactions',
      query: {'limit': '$limit', 'offset': '$offset'},
    );
    return (data['transactions'] as List? ?? [])
        .map((e) => LedgerEntry.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// GET /accounts 账户列表（v0.1.0 服务端未提供，客户端缓存已创建账户）。
  ///
  /// 说明：服务端 v0.1.0 无 GET /accounts 端点；客户端在本会话内缓存
  /// 创建/使用过的账户，避免全量接口缺失影响操作台使用。
  Future<List<Account>> listAccounts() async {
    throw ApiException(501, 'v0.1.0 服务端未提供账户列表端点，请使用最近账户');
  }

  // ---------- 优惠券（M2） ----------

  /// POST /accounts/{id}/coupons 发放优惠券（批量 + 幂等，幂等键 = batchNo）。
  Future<IssueResult> issueCoupons(
    String accountId, {
    required String type, // discount / full_reduction
    int? rate,
    int? threshold,
    int? amount,
    required String scope,
    String? productId,
    required DateTime expiresAt,
    required int count,
    required String batchNo,
    String? note,
  }) async {
    final data = await _request(
      'POST',
      '/accounts/$accountId/coupons',
      body: {
        'type': type,
        'rate': ?rate,
        'threshold': threshold == null
            ? null
            : {'amount': threshold, 'currency': 'CNY'},
        'amount': amount == null ? null : {'amount': amount, 'currency': 'CNY'},
        'scope': scope,
        'product_id': ?productId,
        'expires_at': expiresAt.toUtc().toIso8601String(),
        'count': count,
        'batch_no': batchNo,
        'note': ?note,
      },
    );
    return IssueResult.fromJson(data);
  }

  /// GET /accounts/{id}/coupons 查询优惠券。
  Future<List<Coupon>> listCoupons(String accountId) async {
    final data = await _request('GET', '/accounts/$accountId/coupons');
    return (data['coupons'] as List? ?? [])
        .map((e) => Coupon.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // ---------- 代金券（M2） ----------

  /// POST /accounts/{id}/vouchers 发放代金券（批量 + 幂等，幂等键 = batchNo）。
  Future<IssueResult> issueVouchers(
    String accountId, {
    required int amount, // 面值（分）
    required String scope,
    String? productId,
    required DateTime expiresAt,
    required int count,
    required String batchNo,
    String? note,
    String? channel,
    String? bonusType,
    String? sourceRef,
  }) async {
    final data = await _request(
      'POST',
      '/accounts/$accountId/vouchers',
      body: {
        'amount': {'amount': amount, 'currency': 'CNY'},
        'scope': scope,
        'product_id': ?productId,
        'expires_at': expiresAt.toUtc().toIso8601String(),
        'count': count,
        'batch_no': batchNo,
        'note': ?note,
        'channel': ?channel,
        'bonus_type': ?bonusType,
        'source_ref': ?sourceRef,
      },
    );
    return IssueResult.fromJson(data);
  }

  /// GET /accounts/{id}/vouchers 查询代金券。
  Future<List<Voucher>> listVouchers(String accountId) async {
    final data = await _request('GET', '/accounts/$accountId/vouchers');
    return (data['vouchers'] as List? ?? [])
        .map((e) => Voucher.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// GET /admin/voucher-pricing-rules 代金券计价规则集（只读，rule:read）。
  Future<List<PricingRuleSet>> listVoucherPricingRules() async {
    final data = await _request('GET', '/admin/voucher-pricing-rules');
    return (data['rule_sets'] as List? ?? [])
        .map((e) => PricingRuleSet.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // ---------- 商品目录（课堂消费定价） ----------

  /// GET /products 商品目录列表。
  Future<List<Product>> listProducts() async {
    final data = await _request('GET', '/products');
    return (data['products'] as List? ?? [])
        .map((e) => Product.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// GET /products/{id} 查询商品。
  Future<Product> getProduct(String id) async {
    final data = await _request('GET', '/products/${Uri.encodeComponent(id)}');
    return Product.fromJson(data);
  }

  /// PUT /products/{id} 幂等录入或更新商品。
  Future<Product> upsertProduct({
    required String id,
    String name = '',
    required String scope,
    required int amount, // 分
    bool? active,
  }) async {
    final data = await _request(
      'PUT',
      '/products/${Uri.encodeComponent(id)}',
      body: {
        'name': name,
        'scope': scope,
        'amount': {'amount': amount, 'currency': 'CNY'},
        'active': ?active,
      },
    );
    return Product.fromJson(data);
  }

  // ---------- 订单与结算（M3） ----------

  /// POST /orders 下单并结算（幂等键 = orderId）。
  Future<Order> settleOrder({
    required String orderId,
    required String customerId,
    required String accountId,
    String? productId,
    String? scope,
    required int amount, // 分
  }) async {
    final data = await _request(
      'POST',
      '/orders',
      body: {
        'order_id': orderId,
        'customer_id': customerId,
        'account_id': accountId,
        'product_id': ?productId,
        'scope': ?scope,
        'amount': {'amount': amount, 'currency': 'CNY'},
      },
    );
    return Order.fromJson(data);
  }

  /// GET /orders/{id} 订单与结算明细。
  Future<Order> getOrder(String orderId) async {
    final data = await _request('GET', '/orders/$orderId');
    return Order.fromJson(data);
  }

  /// GET /orders 订单列表（v0.1.0 服务端未提供，客户端缓存本会话订单）。
  Future<List<Order>> listOrders() async {
    throw ApiException(501, 'v0.1.0 服务端未提供订单列表端点');
  }

  // ---------- 对账与可查（M4） ----------

  /// GET /reconcile/consistency 一致性校验。
  Future<List<Discrepancy>> checkConsistency() async {
    final data = await _request('GET', '/reconcile/consistency');
    return (data['discrepancies'] as List? ?? [])
        .map((e) => Discrepancy.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// POST /reconcile/bank 对公打款核对（上传银行流水 CSV）。
  Future<Map<String, dynamic>> reconcileBankRaw(String csv) async {
    final uri = _uri('/reconcile/bank');
    late http.Response resp;
    try {
      resp = await _client.post(
        uri,
        headers: {..._headers(), 'Content-Type': 'text/csv'},
        body: csv,
      );
    } catch (e) {
      throw ApiException(0, '无法连接服务端：$e');
    }
    Map<String, dynamic> data;
    try {
      data = jsonDecode(resp.body) as Map<String, dynamic>;
    } catch (_) {
      throw ApiException(resp.statusCode, resp.body);
    }
    if (resp.statusCode >= 400) {
      throw ApiException(
        resp.statusCode,
        (data['error'] as String?) ?? 'HTTP ${resp.statusCode}',
      );
    }
    return data;
  }

  /// POST /reconcile/bank 对公打款核对（解析为 BankReport）。
  Future<BankReport> reconcileBankFile(String csv) async {
    return BankReport.fromJson(await reconcileBankRaw(csv));
  }

  /// POST /pay 发起支付（渠道 API 金额单位为元）。
  Future<Map<String, dynamic>> channelPay({
    required String orderId,
    required double amountYuan,
    String? subject,
  }) async {
    return _request(
      'POST',
      '/pay',
      body: {
        'order_id': orderId,
        'amount': amountYuan,
        'subject': ?subject,
      },
    );
  }

  /// GET /query/{order_id} 查询支付状态。
  Future<Map<String, dynamic>> getPaymentStatus(String orderId) async {
    return _request('GET', '/query/${Uri.encodeComponent(orderId)}');
  }

  /// POST /refund 渠道退款（金额单位为元）。
  Future<Map<String, dynamic>> channelRefund({
    required String orderId,
    required double refundAmountYuan,
    String? reason,
  }) async {
    return _request(
      'POST',
      '/refund',
      body: {
        'order_id': orderId,
        'refund_amount': refundAmountYuan,
        'reason': ?reason,
      },
    );
  }

  /// GET /accounts/{id}/statement 账单导出。
  Future<Statement> getStatement(String accountId) async {
    final data = await _request('GET', '/accounts/$accountId/statement');
    return Statement.fromJson(data);
  }
}
