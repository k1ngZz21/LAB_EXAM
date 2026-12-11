import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:myapp/main.dart';

void main() {
  testWidgets('dashboard displays bookstore summaries', (tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const BookstoreApp());
    await tester.pumpAndSettle();

    expect(find.text('Welcome back, Admin!'), findsOneWidget);
    expect(find.text('Total Books'), findsOneWidget);
    expect(find.text('1,284'), findsOneWidget);
    expect(find.text('Recent Transactions'), findsOneWidget);
    expect(find.text('Best-Selling Books'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('admin menu opens the profile page on mobile', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const BookstoreApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Admin options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('My profile'));
    await tester.pumpAndSettle();

    expect(find.text('Admin Profile'), findsOneWidget);
    expect(find.text('alex.morgan@bookstore.com'), findsNWidgets(2));
    expect(find.text('Save changes'), findsOneWidget);

    await tester.enterText(
      find.byType(TextFormField).first,
      'Alex Morgan Reed',
    );
    await tester.ensureVisible(find.text('Save changes'));
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(
      find.text('Profile changes saved for this session.'),
      findsOneWidget,
    );
    expect(find.text('AR'), findsNWidgets(2));

    await tester.tap(find.byTooltip('Open navigation'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Book Inventory'));
    await tester.pumpAndSettle();
    expect(find.text('Book Inventory'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });
}
