/// 解析服务端金额字段：兼容 Money 对象 {"amount": 分, "currency": "CNY"} 与整数分。
int parseMoneyCents(dynamic value) {
  if (value == null) return 0;
  if (value is num) return value.toInt();
  if (value is Map) {
    final amount = value['amount'];
    if (amount is num) return amount.toInt();
  }
  throw FormatException('无法解析金额：$value');
}
