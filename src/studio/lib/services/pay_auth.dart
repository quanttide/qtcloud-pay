// qtcloud-auth 用户登录：账号密码换取访问 JWT（不做客户端侧权限逻辑）。

import 'dart:convert';

import 'package:http/http.dart' as http;

class PayAuthException implements Exception {
  const PayAuthException(this.message, [this.status = 0]);

  final String message;
  final int status;

  @override
  String toString() => message;
}

abstract class PayAuthApi {
  Future<String> login({required String username, required String password});
}

class HttpPayAuthApi implements PayAuthApi {
  HttpPayAuthApi({http.Client? client, String? baseUrl})
    : _client = client ?? http.Client(),
      baseUrl =
          baseUrl ??
          const String.fromEnvironment(
            'QTCLOUD_AUTH_BASE_URL',
            defaultValue: 'https://api.quanttide.com/qtcloud-auth',
          );

  final http.Client _client;
  final String baseUrl;

  static const _timeout = Duration(seconds: 90);

  @override
  Future<String> login({
    required String username,
    required String password,
  }) async {
    late http.Response resp;
    try {
      resp = await _client
          .post(
            Uri.parse('$baseUrl/oauth/token'),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: {
              'grant_type': 'password',
              'username': username,
              'password': password,
            },
          )
          .timeout(_timeout);
    } catch (e) {
      throw PayAuthException('无法连接身份云：$e');
    }
    if (resp.statusCode >= 502 && resp.statusCode <= 504) {
      throw PayAuthException('认证服务正在唤醒，请稍后重试', resp.statusCode);
    }
    Map<String, dynamic> body;
    try {
      body = jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      throw PayAuthException('登录响应不是 JSON（HTTP ${resp.statusCode}）', resp.statusCode);
    }
    if (resp.statusCode != 200) {
      final err = body['error'];
      final description = body['error_description'];
      throw PayAuthException(
        description is String && description.isNotEmpty
            ? description
            : (err is String ? err : '登录失败（HTTP ${resp.statusCode}）'),
        resp.statusCode,
      );
    }
    final token = (body['access_token'] ?? '') as String;
    if (token.isEmpty) {
      throw const PayAuthException('登录响应没有访问令牌');
    }
    return token;
  }
}
