import 'package:bei_bei_word/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('应用根可渲染并展示登录页', (WidgetTester tester) async {
    await tester.pumpWidget(const BeiBeiApp());
    expect(find.text('贝贝单词'), findsOneWidget);
    expect(find.text('进入贝贝单词'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
  });
}
