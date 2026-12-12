import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:myapp/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('dashboard loads and inventory navigation works', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const BookTrackApp());
    await tester.pumpAndSettle();

    expect(find.text('BookTrack'), findsOneWidget);
    expect(find.text('Book inventory overview'), findsOneWidget);
    expect(find.text('Total books'), findsOneWidget);

    await tester.tap(find.text('Book Inventory'));
    await tester.pumpAndSettle();
    expect(find.text('Book inventory'), findsOneWidget);
    expect(find.text('The Midnight Library'), findsOneWidget);

    await tester.tap(find.text('Add book'));
    await tester.pumpAndSettle();
    expect(find.text('Add a book'), findsOneWidget);
    expect(find.text('Book title'), findsOneWidget);
  });

  testWidgets('checkout and return update loan and transaction records', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const BookTrackApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Borrowed Books'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New checkout'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'Jordan Lee');
    await tester.enterText(find.byType(TextFormField).at(1), '555-0123');
    await tester.tap(find.text('Confirm checkout'));
    await tester.pumpAndSettle();
    expect(find.text('Jordan Lee'), findsOneWidget);

    final horizontalTable = find.byWidgetPredicate(
      (widget) =>
          widget is SingleChildScrollView &&
          widget.scrollDirection == Axis.horizontal,
    );
    await tester.drag(horizontalTable, const Offset(-500, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Return').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm return'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Returned Books'));
    await tester.pumpAndSettle();
    expect(find.text('Jordan Lee'), findsOneWidget);

    await tester.tap(find.text('Transactions'));
    await tester.pumpAndSettle();
    expect(find.text('Return'), findsOneWidget);
    expect(find.text('Jordan Lee'), findsNWidgets(2));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await tester.pumpWidget(const BookTrackApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Transactions'));
    await tester.pumpAndSettle();
    expect(find.text('Jordan Lee'), findsNWidgets(2));
  });

  testWidgets('mobile navigation opens and selects sections', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const BookTrackApp());
    await tester.pumpAndSettle();
    expect(find.text('Dashboard'), findsNWidgets(2));

    await tester.tap(find.byTooltip('Open navigation'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Categories').last);
    await tester.pumpAndSettle();

    expect(find.text('Your collections'), findsOneWidget);
  });
}
