// 冒烟测试：商品页公开可看；钱包页签要登录（登录/登出切换）。
// 通过注入内存替身 AuthService（不发网络请求）测试主流程。

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:qtcloud_pay_lite/main.dart';
import 'package:qtcloud_pay_lite/screens/login_screen.dart';
import 'package:qtcloud_pay_lite/services/auth_service.dart';

/// 内存替身：token 存于字段，不发网络请求。
class _FakeAuth extends AuthService {
  _FakeAuth({this.token});

  String? token;
  bool logoutCalled = false;

  @override
  Future<String?> storedToken() async => token;

  @override
  Future<String> login({required String username, required String password}) async {
    token = 'fake-token';
    return token!;
  }

  @override
  Future<void> logout() async {
    token = null;
    logoutCalled = true;
  }
}

/// 切到「钱包」页签。
Future<void> _openWalletTab(WidgetTester tester) async {
  await tester.tap(find.text('钱包').last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('默认进商品页：不登录也能看到商品与价格', (WidgetTester tester) async {
    await tester.pumpWidget(MainApp(auth: _FakeAuth()));
    await tester.pump();

    expect(find.text('商品与价格'), findsOneWidget);
    expect(find.text('一对一咨询预约'), findsOneWidget);
    expect(find.text('超额申请额度'), findsOneWidget);
    expect(find.text('日常课程'), findsOneWidget);
    expect(find.text('按职级档位 100–500 元/小时'), findsOneWidget);
    expect(find.text('100 元/次'), findsWidgets);
    expect(find.byType(LoginScreen), findsNothing);
  });

  testWidgets('未登录切钱包页签：给登录入口，点了进登录页', (WidgetTester tester) async {
    await tester.pumpWidget(MainApp(auth: _FakeAuth()));
    await tester.pump();

    await _openWalletTab(tester);
    expect(find.text('登录后查看自己的钱包'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, '登录量潮账号'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.widgetWithText(FilledButton, '登录'), findsOneWidget);
  });

  testWidgets('有 token 时钱包页签直接显示钱包（flutter_test 环境 HTTP 400 → 兜底错误）',
      (WidgetTester tester) async {
    await tester.pumpWidget(MainApp(auth: _FakeAuth(token: 'saved-token')));
    await tester.pumpAndSettle();

    await _openWalletTab(tester);
    expect(find.byType(LoginScreen), findsNothing);
    expect(find.text('加载钱包失败，请稍后重试'), findsOneWidget);
  });

  testWidgets('登录成功后进钱包', (WidgetTester tester) async {
    final auth = _FakeAuth();
    await tester.pumpWidget(MainApp(auth: auth));
    await tester.pump();

    await _openWalletTab(tester);
    await tester.tap(find.widgetWithText(FilledButton, '登录量潮账号'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'alice');
    await tester.enterText(find.byType(TextField).last, 'secret');
    await tester.tap(find.widgetWithText(FilledButton, '登录'));
    await tester.pumpAndSettle();

    expect(auth.token, 'fake-token');
    expect(find.byType(LoginScreen), findsNothing);
    expect(find.text('加载钱包失败，请稍后重试'), findsOneWidget);
  });

  testWidgets('登出后钱包页签回到登录提示', (WidgetTester tester) async {
    final auth = _FakeAuth(token: 'saved-token');
    await tester.pumpWidget(MainApp(auth: auth));
    await tester.pumpAndSettle();

    await _openWalletTab(tester);
    await tester.tap(find.byTooltip('退出登录'));
    await tester.pumpAndSettle();

    expect(auth.logoutCalled, isTrue);
    expect(find.text('登录后查看自己的钱包'), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);
  });
}
