// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:myapp/main.dart';

void main() {
  testWidgets('Bookhaven renders the shop', (WidgetTester tester) async {
    await tester.pumpWidget(const BookhavenApp());
    await tester.pump();

    expect(find.text('Bookhaven'), findsWidgets);
    expect(find.text('Popular this week'), findsOneWidget);
    expect(find.text('Browse by category'), findsOneWidget);
  });
}
