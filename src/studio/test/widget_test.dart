import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qtcloud_pay_studio/main.dart';

void main() {
  testWidgets('首页：里程碑与三个工作页入口', (tester) async {
    await tester.pumpWidget(const PayStudioApp(token: 'test-token'));
    await tester.pumpAndSettle();

    expect(find.text('账本核心工作台 v0.1.0'), findsOneWidget);
    expect(find.text('里程碑进度'), findsOneWidget);
    expect(find.text('快捷入口'), findsOneWidget);
  });

  testWidgets('导航：交易 / 订单 / 交付三页按契约渲染', (tester) async {
    // 加宽测试窗口，避免长表格横向溢出干扰断言。
    tester.view.physicalSize = const Size(1600, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const PayStudioApp(token: 'test-token'));
    await tester.pumpAndSettle();

    // 交易页：订单（钱）与交付（物）两栏并排。
    await tester.tap(find.text('交易').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('PAY202612010900001234567891'), findsWidgets);
    expect(find.text('交付（物）'), findsWidgets);
    expect(find.textContaining('无交付记录'), findsOneWidget); // 未支付的那单

    // 订单页：只有钱的列。
    await tester.tap(find.text('订单').first);
    await tester.pumpAndSettle();
    expect(find.text('已收'), findsOneWidget);
    expect(find.text('待付'), findsWidgets); // 统计卡与状态徽标各一处
    expect(find.text('渠道交易号'), findsOneWidget);
    expect(find.text('交付物'), findsNothing); // 不与交付混列

    // 交付页：只有物的列。
    await tester.tap(find.text('交付').first);
    await tester.pumpAndSettle();
    expect(find.text('欠账（待发）'), findsOneWidget);
    expect(find.text('交付物'), findsOneWidget);
    expect(find.text('渠道交易号'), findsNothing); // 不与订单混列
  });
}
