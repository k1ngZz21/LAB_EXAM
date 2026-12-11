import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:myapp/main.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late CustomerDatabase database;

  setUp(() {
    sqfliteFfiInit();
    database = CustomerDatabase.forTesting(
      databasePath: inMemoryDatabasePath,
      factory: databaseFactoryFfi,
    );
  });

  tearDown(() async {
    await database.close();
  });

  testWidgets('registration form validates and writes through to SQLite', (
    tester,
  ) async {
    await tester.pumpWidget(_RegistrationHarness(database: database));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open Registration'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('save-customer-button')));
    await tester.pumpAndSettle();
    expect(find.text('Full Name is required.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('customer-name-field')),
      'Avery Reader',
    );
    await tester.enterText(
      find.byKey(const Key('customer-email-field')),
      'invalid-email',
    );
    await tester.enterText(
      find.byKey(const Key('customer-phone-field')),
      '5550101234',
    );
    await tester.enterText(
      find.byKey(const Key('customer-address-field')),
      '12 Book Lane',
    );
    await tester.tap(find.byKey(const Key('save-customer-button')));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email address.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('customer-email-field')),
      'avery@example.com',
    );
    final saveButton = tester.widget<FilledButton>(
      find.byKey(const Key('save-customer-button')),
    );
    await tester.runAsync(() async {
      saveButton.onPressed!.call();
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pumpAndSettle();

    final data = (await tester.runAsync(database.loadDashboardData))!;
    expect(data.totalCustomers, 1);
    expect(data.customers.single.name, 'Avery Reader');
    expect(data.customers.single.email, 'avery@example.com');
    expect(data.customers.single.displayId, 'CUST-000001');
    expect(data.customers.single.registrationDate, isA<DateTime>());
    await tester.runAsync(database.close);
  });

  test(
    'duplicate email is rejected and customer profile updates persist',
    () async {
      final customer = await database.addCustomer(
        name: 'Avery Reader',
        email: 'avery@example.com',
        phone: '5550101234',
        address: '12 Book Lane',
      );

      await expectLater(
        database.addCustomer(
          name: 'Another Reader',
          email: 'AVERY@example.com',
          phone: '5550109876',
          address: '34 Novel Street',
        ),
        throwsA(isA<DuplicateCustomerEmailException>()),
      );

      final updated = await database.updateCustomer(
        id: customer.id,
        name: 'Avery Booklover',
        email: 'avery@example.com',
        phone: '5550101234',
        address: '12 Book Lane, Suite 2',
      );
      expect(updated.displayId, customer.displayId);
      expect(updated.name, 'Avery Booklover');
      expect(updated.address, '12 Book Lane, Suite 2');
    },
  );

  test(
    'customer deletion is confirmed by caller and protects purchases',
    () async {
      final customer = await database.addCustomer(
        name: 'Avery Reader',
        email: 'avery@example.com',
        phone: '5550101234',
        address: '12 Book Lane',
      );
      final db = await database.database;
      await db.execute(
        'CREATE TABLE orders (id INTEGER PRIMARY KEY, customer_id INTEGER NOT NULL)',
      );
      await db.insert('orders', {'customer_id': customer.id});

      await expectLater(
        database.deleteCustomer(customer.id),
        throwsA(isA<CustomerHasPurchasesException>()),
      );
      expect((await database.loadDashboardData()).totalCustomers, 1);
    },
  );

  test('purchase history and reports use linked database records', () async {
    final customer = await database.addCustomer(
      name: 'Avery Reader',
      email: 'avery@example.com',
      phone: '5550101234',
      address: '12 Book Lane',
    );
    final db = await database.database;
    await db.execute('''
      CREATE TABLE books (
        id INTEGER PRIMARY KEY,
        title TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY,
        customer_id INTEGER NOT NULL,
        transaction_date TEXT NOT NULL,
        total_amount REAL NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE transaction_items (
        id INTEGER PRIMARY KEY,
        transaction_id INTEGER NOT NULL,
        book_id INTEGER NOT NULL,
        quantity INTEGER NOT NULL,
        unit_price REAL NOT NULL
      )
    ''');

    final firstPurchase = DateTime.now().toIso8601String();
    final secondPurchase = DateTime.now()
        .subtract(const Duration(days: 1))
        .toIso8601String();
    final olderPurchase = DateTime.now()
        .subtract(const Duration(days: 40))
        .toIso8601String();
    await db.insert('books', {'id': 10, 'title': 'The Paper Garden'});
    await db.insert('transactions', {
      'id': 501,
      'customer_id': customer.id,
      'transaction_date': firstPurchase,
      'total_amount': 40.0,
    });
    await db.insert('transaction_items', {
      'transaction_id': 501,
      'book_id': 10,
      'quantity': 2,
      'unit_price': 20.0,
    });
    await db.insert('transactions', {
      'id': 502,
      'customer_id': customer.id,
      'transaction_date': secondPurchase,
      'total_amount': 15.0,
    });
    await db.insert('transaction_items', {
      'transaction_id': 502,
      'book_id': 10,
      'quantity': 1,
      'unit_price': 15.0,
    });
    await db.insert('transactions', {
      'id': 503,
      'customer_id': customer.id,
      'transaction_date': olderPurchase,
      'total_amount': 1000.0,
    });
    await db.insert('transaction_items', {
      'transaction_id': 503,
      'book_id': 10,
      'quantity': 1,
      'unit_price': 1000.0,
    });

    final history = await database.loadCustomerPurchaseHistory(customer.id);
    expect(history.sourceAvailable, isTrue);
    expect(history.totalPurchases, 3);
    expect(history.totalAmount, 1055);
    expect(history.records, hasLength(3));
    expect(history.records.first.bookTitle, 'The Paper Garden');
    expect(history.records.first.quantity, 2);

    final report = await database.loadCustomerReport(
      startDate: DateTime.now().subtract(const Duration(days: 7)),
      endDate: DateTime.now(),
      period: 'daily',
    );
    expect(report.purchaseSourceAvailable, isTrue);
    expect(report.totalPurchases, 2);
    expect(report.totalSales, 55);
    expect(report.returningCustomers, 1);
    expect(report.topCustomers.single.name, 'Avery Reader');

    final dashboard = await database.loadDashboardData();
    expect(dashboard.totalPurchases, 3);
    expect(dashboard.returningCustomers, 1);
  });

  test(
    'missing transaction schema is reported as unavailable, not fabricated',
    () async {
      final customer = await database.addCustomer(
        name: 'Avery Reader',
        email: 'avery@example.com',
        phone: '5550101234',
        address: '12 Book Lane',
      );
      final history = await database.loadCustomerPurchaseHistory(customer.id);
      final report = await database.loadCustomerReport(
        startDate: DateTime(2000),
        endDate: DateTime.now(),
        period: 'monthly',
      );

      expect(history.sourceAvailable, isFalse);
      expect(history.records, isEmpty);
      expect(report.purchaseSourceAvailable, isFalse);
      expect(report.totalSales, 0);
      expect(report.topCustomers, isEmpty);
    },
  );
}

class _RegistrationHarness extends StatefulWidget {
  const _RegistrationHarness({required this.database});

  final CustomerDatabase database;

  @override
  State<_RegistrationHarness> createState() => _RegistrationHarnessState();
}

class _RegistrationHarnessState extends State<_RegistrationHarness> {
  String? _savedCustomerId;

  Future<void> _openForm(BuildContext dialogContext) async {
    final customer = await showDialog<Customer>(
      context: dialogContext,
      builder: (context) => CustomerFormDialog(database: widget.database),
    );
    if (customer == null || !mounted) return;
    setState(() => _savedCustomerId = customer.displayId);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FilledButton(
                  onPressed: () => _openForm(context),
                  child: const Text('Open Registration'),
                ),
                if (_savedCustomerId != null) Text(_savedCustomerId!),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
