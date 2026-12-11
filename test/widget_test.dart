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
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const BookhavenApp());
    await tester.pump();

    expect(find.text('Bookhaven'), findsWidgets);
    expect(find.text('Popular this week'), findsOneWidget);
    expect(find.text('Sales & Orders'), findsOneWidget);
    expect(find.text('Book Inventory'), findsOneWidget);
    expect(find.text('Customers'), findsOneWidget);
    expect(find.text('Reports'), findsOneWidget);
  });

  testWidgets('Bookhaven navigation collapses to a menu on narrow screens', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const BookhavenApp());
    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();

    expect(find.text('Sales & Orders'), findsOneWidget);
    expect(find.text('Book Inventory'), findsOneWidget);
    expect(find.text('Customers'), findsOneWidget);
    expect(find.text('Reports'), findsOneWidget);
  });
}
