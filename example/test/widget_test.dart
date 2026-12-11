// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';

import 'package:pp_bluetooth_kit_flutter_example/main.dart';

void main() {
  testWidgets('home opens calculate form', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    expect(find.text('Device · 扫描设备'), findsOneWidget);
    await tester.tap(find.text('Calculate · 体成分计算'));
    await tester.pumpAndSettle();
    expect(find.text('CF577 示例测量数据。请改为实际用户资料后计算。'), findsOneWidget);
    expect(find.text('身高 (cm)'), findsOneWidget);
  });
}
