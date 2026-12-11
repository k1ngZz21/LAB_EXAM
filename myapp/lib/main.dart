import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const _coffee = Color(0xFF3B2923);
const _cream = Color(0xFFFFF9F0);
const _terracotta = Color(0xFFA66A45);
const _beige = Color(0xFFEADBC8);
const _olive = Color(0xFF6B705C);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }
  runApp(const MyApp());
}

class Customer {
  const Customer({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.address,
    required this.registrationDate,
  });

  final int id;
  final String name;
  final String email;
  final String phone;
  final String address;
  final DateTime registrationDate;

  String get displayId => 'CUST-${id.toString().padLeft(6, '0')}';

  factory Customer.fromMap(Map<String, Object?> row) {
    return Customer(
      id: row['id']! as int,
      name: row['name']! as String,
      email: row['email']! as String,
      phone: row['phone']! as String,
      address: row['address']! as String,
      registrationDate: DateTime.parse(row['registration_date']! as String),
    );
  }
}

class CustomerDashboardData {
  const CustomerDashboardData({
    required this.customers,
    required this.totalCustomers,
    required this.newCustomers,
    required this.returningCustomers,
    required this.totalPurchases,
    required this.purchaseSourceAvailable,
    required this.returningCustomerIds,
    required this.monthlyRegistrations,
  });

  final List<Customer> customers;
  final int totalCustomers;
  final int newCustomers;
  final int returningCustomers;
  final int totalPurchases;
  final bool purchaseSourceAvailable;
  final Set<int> returningCustomerIds;
  final List<int> monthlyRegistrations;
}

class PurchaseRecord {
  const PurchaseRecord({
    required this.customerId,
    required this.transactionId,
    required this.bookTitle,
    required this.quantity,
    required this.purchaseDate,
    required this.totalAmount,
    required this.transactionTotal,
  });

  final int customerId;
  final String transactionId;
  final String? bookTitle;
  final int? quantity;
  final DateTime? purchaseDate;
  final double? totalAmount;
  final double? transactionTotal;
}

class CustomerPurchaseHistory {
  const CustomerPurchaseHistory({
    required this.sourceAvailable,
    required this.records,
    required this.totalPurchases,
    required this.totalAmount,
    required this.totalAmountAvailable,
  });

  final bool sourceAvailable;
  final List<PurchaseRecord> records;
  final int totalPurchases;
  final double totalAmount;
  final bool totalAmountAvailable;
}

class CustomerReportData {
  const CustomerReportData({
    required this.totalRegistered,
    required this.newRegistrations,
    required this.returningCustomers,
    required this.totalPurchases,
    required this.totalSales,
    required this.salesAvailable,
    required this.registrationsByPeriod,
    required this.salesByPeriod,
    required this.topCustomers,
    required this.purchaseSourceAvailable,
  });

  final int totalRegistered;
  final int newRegistrations;
  final int returningCustomers;
  final int totalPurchases;
  final double totalSales;
  final bool salesAvailable;
  final Map<String, int> registrationsByPeriod;
  final Map<String, double> salesByPeriod;
  final List<({String name, int purchases, double amount})> topCustomers;
  final bool purchaseSourceAvailable;
}

class DuplicateCustomerEmailException implements Exception {
  const DuplicateCustomerEmailException();

  @override
  String toString() => 'A customer with this email address already exists.';
}

class CustomerHasPurchasesException implements Exception {
  const CustomerHasPurchasesException(this.recordCount);

  final int recordCount;

  @override
  String toString() =>
      'This customer has $recordCount purchase record(s). '
      'Delete is blocked to preserve purchase history.';
}

class CustomerDatabase {
  CustomerDatabase._({this._databasePath, this._factory});

  static final CustomerDatabase instance = CustomerDatabase._();

  @visibleForTesting
  CustomerDatabase.forTesting({
    required String databasePath,
    required DatabaseFactory factory,
  }) : this._(databasePath: databasePath, factory: factory);

  final String? _databasePath;
  final DatabaseFactory? _factory;
  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    final factory = _factory ?? databaseFactory;
    final databasePath =
        _databasePath ??
        p.join(await factory.getDatabasesPath(), 'customer_registration.db');
    _database = await factory.openDatabase(
      databasePath,
      options: OpenDatabaseOptions(
        version: 2,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE customers (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              name TEXT NOT NULL,
              email TEXT NOT NULL,
              phone TEXT NOT NULL,
              address TEXT NOT NULL,
              registration_date TEXT NOT NULL
            )
          ''');
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          if (oldVersion < 2) {
            final registeredAt = DateTime.now().toIso8601String();
            await db.execute(
              "ALTER TABLE customers ADD COLUMN registration_date TEXT NOT NULL DEFAULT ''",
            );
            await db.update('customers', {
              'registration_date': registeredAt,
            }, where: "registration_date = ''");
          }
        },
      ),
    );
    return _database!;
  }

  Future<Customer> addCustomer({
    required String name,
    required String email,
    required String phone,
    required String address,
  }) async {
    final db = await database;
    final registeredAt = DateTime.now();
    return db.transaction((transaction) async {
      await _ensureUniqueEmail(transaction, email);
      final id = await transaction.insert('customers', {
        'name': name.trim(),
        'email': email.trim(),
        'phone': phone.trim(),
        'address': address.trim(),
        'registration_date': registeredAt.toIso8601String(),
      });
      return Customer(
        id: id,
        name: name.trim(),
        email: email.trim(),
        phone: phone.trim(),
        address: address.trim(),
        registrationDate: registeredAt,
      );
    });
  }

  Future<Customer> updateCustomer({
    required int id,
    required String name,
    required String email,
    required String phone,
    required String address,
  }) async {
    final db = await database;
    return db.transaction((transaction) async {
      await _ensureUniqueEmail(transaction, email, excludingId: id);
      await transaction.update(
        'customers',
        {
          'name': name.trim(),
          'email': email.trim(),
          'phone': phone.trim(),
          'address': address.trim(),
        },
        where: 'id = ?',
        whereArgs: [id],
      );
      final rows = await transaction.query(
        'customers',
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isEmpty) {
        throw StateError('The customer no longer exists.');
      }
      return Customer.fromMap(rows.single);
    });
  }

  Future<void> _ensureUniqueEmail(
    DatabaseExecutor db,
    String email, {
    int? excludingId,
  }) async {
    final rows = await db.query(
      'customers',
      columns: ['id'],
      where: excludingId == null
          ? 'LOWER(email) = LOWER(?)'
          : 'LOWER(email) = LOWER(?) AND id != ?',
      whereArgs: excludingId == null
          ? [email.trim()]
          : [email.trim(), excludingId],
      limit: 1,
    );
    if (rows.isNotEmpty) throw const DuplicateCustomerEmailException();
  }

  Future<void> deleteCustomer(int id) async {
    final db = await database;
    await db.transaction((transaction) async {
      final purchaseCount = await _purchaseCountForCustomer(transaction, id);
      if (purchaseCount > 0) {
        throw CustomerHasPurchasesException(purchaseCount);
      }
      await transaction.delete('customers', where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<int> _purchaseCountForCustomer(
    DatabaseExecutor db,
    int customerId,
  ) async {
    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name IN ('transactions', 'orders', 'purchases')",
    );
    var count = 0;
    for (final row in tables) {
      final table = row['name']! as String;
      final columns = await db.rawQuery('PRAGMA table_info($table)');
      if (!columns.any((column) => column['name'] == 'customer_id')) continue;
      count +=
          Sqflite.firstIntValue(
            await db.rawQuery(
              'SELECT COUNT(*) FROM $table WHERE customer_id = ?',
              [customerId],
            ),
          ) ??
          0;
    }
    return count;
  }

  Future<CustomerPurchaseHistory> loadCustomerPurchaseHistory(
    int customerId,
  ) async {
    final loaded = await _readPurchaseRecords(customerId: customerId);
    final groupedTransactions = <String, List<PurchaseRecord>>{};
    for (final record in loaded.records) {
      groupedTransactions
          .putIfAbsent(record.transactionId, () => <PurchaseRecord>[])
          .add(record);
    }
    var totalAmountAvailable = true;
    var totalAmount = 0.0;
    for (final transactionRecords in groupedTransactions.values) {
      final headerTotal = transactionRecords
          .map((record) => record.transactionTotal)
          .whereType<double>()
          .toList();
      if (headerTotal.isNotEmpty) {
        totalAmount += headerTotal.first;
      } else if (transactionRecords.every(
        (record) => record.totalAmount != null,
      )) {
        totalAmount += transactionRecords.fold(
          0,
          (sum, record) => sum + record.totalAmount!,
        );
      } else {
        totalAmountAvailable = false;
      }
    }
    return CustomerPurchaseHistory(
      sourceAvailable: loaded.sourceAvailable,
      records: loaded.records,
      totalPurchases: groupedTransactions.length,
      totalAmount: totalAmount,
      totalAmountAvailable: totalAmountAvailable && loaded.sourceAvailable,
    );
  }

  Future<CustomerReportData> loadCustomerReport({
    required DateTime startDate,
    required DateTime endDate,
    required String period,
  }) async {
    final db = await database;
    final customers = (await db.query('customers'))
        .map(Customer.fromMap)
        .toList();
    final purchases = await _readPurchaseRecords();
    final endExclusive = DateTime(endDate.year, endDate.month, endDate.day + 1);
    final registrations = customers
        .where(
          (customer) =>
              !customer.registrationDate.isBefore(startDate) &&
              customer.registrationDate.isBefore(endExclusive),
        )
        .toList();
    final purchasesInRange = purchases.records.where((record) {
      final date = record.purchaseDate;
      return date != null &&
          !date.isBefore(startDate) &&
          date.isBefore(endExclusive);
    }).toList();

    final registrationBuckets = <String, int>{};
    for (final customer in registrations) {
      final key = _reportPeriodKey(customer.registrationDate, period);
      registrationBuckets.update(key, (count) => count + 1, ifAbsent: () => 1);
    }

    final groupedTransactions = <String, List<PurchaseRecord>>{};
    for (final record in purchasesInRange) {
      groupedTransactions
          .putIfAbsent(
            '${record.customerId}:${record.transactionId}',
            () => <PurchaseRecord>[],
          )
          .add(record);
    }

    final purchaseCounts = <int, Set<String>>{};
    final sales = <int, double>{};
    final salesBuckets = <String, double>{};
    var salesAvailable = purchases.sourceAvailable;
    for (final entry in groupedTransactions.entries) {
      final record = entry.value.first;
      purchaseCounts
          .putIfAbsent(record.customerId, () => <String>{})
          .add(record.transactionId);
      final headerTotals = entry.value
          .map((item) => item.transactionTotal)
          .whereType<double>()
          .toList();
      final headerTotal = headerTotals.isEmpty ? null : headerTotals.first;
      final allLineAmountsAvailable = entry.value.every(
        (item) => item.totalAmount != null,
      );
      if (headerTotal == null && !allLineAmountsAvailable) {
        salesAvailable = false;
        continue;
      }
      final amount =
          headerTotal ??
          entry.value.fold<double>(
            0,
            (total, item) => total + item.totalAmount!,
          );
      sales.update(
        record.customerId,
        (total) => total + amount,
        ifAbsent: () => amount,
      );
      final periodKey = _reportPeriodKey(record.purchaseDate!, period);
      salesBuckets.update(
        periodKey,
        (total) => total + amount,
        ifAbsent: () => amount,
      );
    }

    final namesById = {
      for (final customer in customers) customer.id: customer.name,
    };
    final returningCustomers = purchaseCounts.values
        .where((transactionIds) => transactionIds.length > 1)
        .length;
    final topCustomers =
        sales.entries
            .map(
              (entry) => (
                name: namesById[entry.key] ?? 'Unknown customer',
                purchases: purchaseCounts[entry.key]?.length ?? 0,
                amount: entry.value,
              ),
            )
            .toList()
          ..sort((a, b) => b.amount.compareTo(a.amount));

    return CustomerReportData(
      totalRegistered: customers.length,
      newRegistrations: registrations.length,
      returningCustomers: returningCustomers,
      totalPurchases: purchaseCounts.values.fold(
        0,
        (total, ids) => total + ids.length,
      ),
      totalSales: sales.values.fold(0, (total, amount) => total + amount),
      salesAvailable: salesAvailable,
      registrationsByPeriod: registrationBuckets,
      salesByPeriod: salesBuckets,
      topCustomers: topCustomers,
      purchaseSourceAvailable: purchases.sourceAvailable,
    );
  }

  String _reportPeriodKey(DateTime date, String period) {
    String twoDigits(int value) => value.toString().padLeft(2, '0');
    switch (period) {
      case 'daily':
        return '${date.year}-${twoDigits(date.month)}-${twoDigits(date.day)}';
      case 'weekly':
        final monday = DateTime(
          date.year,
          date.month,
          date.day,
        ).subtract(Duration(days: date.weekday - DateTime.monday));
        return '${monday.year}-${twoDigits(monday.month)}-${twoDigits(monday.day)}';
      default:
        return '${date.year}-${twoDigits(date.month)}';
    }
  }

  Future<({bool sourceAvailable, List<PurchaseRecord> records})>
  _readPurchaseRecords({int? customerId}) async {
    final db = await database;
    final tableRows = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name IN ('transactions', 'orders', 'purchases')",
    );
    final tableNames = tableRows.map((row) => row['name']! as String).toSet();
    String? parentTable;
    List<String> parentColumns = [];
    for (final candidate in ['transactions', 'orders', 'purchases']) {
      if (!tableNames.contains(candidate)) continue;
      final columns = await _columnsFor(db, candidate);
      if (_firstColumn(columns, ['customer_id', 'customerId']) == null) {
        continue;
      }
      if (_firstColumn(columns, [
            'transaction_id',
            'order_id',
            'purchase_id',
            'id',
          ]) ==
          null) {
        continue;
      }
      parentTable = candidate;
      parentColumns = columns;
      break;
    }
    if (parentTable == null) {
      return (sourceAvailable: false, records: <PurchaseRecord>[]);
    }

    final customerColumn = _firstColumn(parentColumns, [
      'customer_id',
      'customerId',
    ])!;
    final transactionColumn = _firstColumn(parentColumns, [
      'transaction_id',
      'order_id',
      'purchase_id',
      'id',
    ])!;
    final parentRows = await db.query(
      parentTable,
      where: customerId == null ? null : '$customerColumn = ?',
      whereArgs: customerId == null ? null : [customerId],
    );

    final itemTable = await _findItemTable(db);
    final bookColumns = await _columnsForIfPresent(db, 'books');
    final bookIdColumn = _firstColumn(bookColumns, ['id', 'book_id']);
    final bookTitleColumn = _firstColumn(bookColumns, [
      'title',
      'book_title',
      'name',
    ]);
    final records = <PurchaseRecord>[];
    for (final parent in parentRows) {
      final transactionId = parent[transactionColumn]?.toString();
      final linkedCustomerId = _intValue(parent[customerColumn]);
      if (transactionId == null || linkedCustomerId == null) continue;

      final itemRows = itemTable == null
          ? <Map<String, Object?>>[]
          : await db.query(
              itemTable.table,
              where: '${itemTable.foreignKey} = ?',
              whereArgs: [parent[transactionColumn]],
            );
      final sourceRows = itemRows.isEmpty ? [parent] : itemRows;
      final parentAmount = _numberValue(
        _firstValue(parent, ['total_amount', 'total', 'amount', 'grand_total']),
      );
      for (final item in sourceRows) {
        final quantity = _intValue(
          _firstValue(item, ['quantity', 'qty']) ??
              _firstValue(parent, ['quantity', 'qty']),
        );
        var title = _stringValue(
          _firstValue(item, ['book_title', 'title', 'book_name', 'name']) ??
              _firstValue(parent, ['book_title', 'title', 'book_name']),
        );
        if (title == null && bookIdColumn != null && bookTitleColumn != null) {
          final itemBookId =
              _firstValue(item, ['book_id']) ??
              _firstValue(parent, ['book_id']);
          if (itemBookId != null) {
            final book = await db.query(
              'books',
              columns: [bookTitleColumn],
              where: '$bookIdColumn = ?',
              whereArgs: [itemBookId],
              limit: 1,
            );
            if (book.isNotEmpty) {
              title = _stringValue(book.first[bookTitleColumn]);
            }
          }
        }

        var amount = _numberValue(
          _firstValue(item, [
            'line_total',
            'subtotal',
            'total_amount',
            'amount',
            'total',
          ]),
        );
        if (amount == null && itemRows.isEmpty) amount = parentAmount;
        if (amount == null) {
          final unitPrice = _numberValue(
            _firstValue(item, ['unit_price', 'price']) ??
                _firstValue(parent, ['unit_price', 'price']),
          );
          if (unitPrice != null && quantity != null) {
            amount = unitPrice * quantity;
          } else if (itemRows.length == 1) {
            amount = parentAmount;
          }
        }
        records.add(
          PurchaseRecord(
            customerId: linkedCustomerId,
            transactionId: transactionId,
            bookTitle: title,
            quantity: quantity,
            purchaseDate: _dateValue(
              _firstValue(parent, [
                    'purchase_date',
                    'transaction_date',
                    'order_date',
                    'created_at',
                    'date',
                  ]) ??
                  _firstValue(item, [
                    'purchase_date',
                    'transaction_date',
                    'order_date',
                    'created_at',
                    'date',
                  ]),
            ),
            totalAmount: amount,
            transactionTotal: parentAmount,
          ),
        );
      }
    }
    return (sourceAvailable: true, records: records);
  }

  Future<List<String>> _columnsFor(Database db, String table) async {
    final rows = await db.rawQuery('PRAGMA table_info($table)');
    return rows.map((row) => row['name']! as String).toList();
  }

  Future<List<String>> _columnsForIfPresent(Database db, String table) async {
    final rows = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name = ?",
      [table],
    );
    return rows.isEmpty ? <String>[] : _columnsFor(db, table);
  }

  Future<({String table, String foreignKey})?> _findItemTable(
    Database db,
  ) async {
    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name IN ('transaction_items', 'order_items', 'purchase_items', 'order_details', 'transaction_details')",
    );
    final available = tables.map((row) => row['name']! as String).toSet();
    for (final candidate in [
      'transaction_items',
      'order_items',
      'purchase_items',
      'order_details',
      'transaction_details',
    ]) {
      if (!available.contains(candidate)) continue;
      final columns = await _columnsFor(db, candidate);
      final foreignKey = _firstColumn(columns, [
        'transaction_id',
        'order_id',
        'purchase_id',
      ]);
      if (foreignKey != null) {
        return (table: candidate, foreignKey: foreignKey);
      }
    }
    return null;
  }

  String? _firstColumn(List<String> columns, List<String> candidates) {
    for (final candidate in candidates) {
      for (final column in columns) {
        if (column.toLowerCase() == candidate.toLowerCase()) return column;
      }
    }
    return null;
  }

  Object? _firstValue(Map<String, Object?> row, List<String> candidates) {
    for (final candidate in candidates) {
      for (final entry in row.entries) {
        if (entry.key.toLowerCase() == candidate.toLowerCase() &&
            entry.value != null) {
          return entry.value;
        }
      }
    }
    return null;
  }

  int? _intValue(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }

  double? _numberValue(Object? value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '');
  }

  String? _stringValue(Object? value) {
    final text = value?.toString().trim();
    return text == null || text.isEmpty ? null : text;
  }

  DateTime? _dateValue(Object? value) {
    if (value is DateTime) return value;
    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value);
    }
    return DateTime.tryParse(value?.toString() ?? '');
  }

  Future<CustomerDashboardData> loadDashboardData() async {
    final db = await database;
    final rows = await db.query('customers', orderBy: 'registration_date DESC');
    final customers = rows.map(Customer.fromMap).toList();
    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month);
    final newCustomers = customers
        .where(
          (customer) =>
              !customer.registrationDate.isBefore(monthStart) &&
              customer.registrationDate.isBefore(
                DateTime(now.year, now.month + 1),
              ),
        )
        .length;

    final monthlyRegistrations = List<int>.filled(6, 0);
    for (final customer in customers) {
      final monthsAgo =
          (now.year - customer.registrationDate.year) * 12 +
          now.month -
          customer.registrationDate.month;
      if (monthsAgo >= 0 && monthsAgo < monthlyRegistrations.length) {
        monthlyRegistrations[5 - monthsAgo]++;
      }
    }

    final purchaseInfo = await _loadPurchaseStats();
    return CustomerDashboardData(
      customers: customers,
      totalCustomers: customers.length,
      newCustomers: newCustomers,
      returningCustomers: purchaseInfo.returningCustomerIds.length,
      totalPurchases: purchaseInfo.totalPurchases,
      purchaseSourceAvailable: purchaseInfo.sourceAvailable,
      returningCustomerIds: purchaseInfo.returningCustomerIds,
      monthlyRegistrations: monthlyRegistrations,
    );
  }

  Future<
    ({int totalPurchases, Set<int> returningCustomerIds, bool sourceAvailable})
  >
  _loadPurchaseStats() async {
    final records = await _readPurchaseRecords();
    final transactionIdsByCustomer = <int, Set<String>>{};
    for (final record in records.records) {
      transactionIdsByCustomer
          .putIfAbsent(record.customerId, () => <String>{})
          .add(record.transactionId);
    }
    return (
      totalPurchases: records.records
          .map((record) => '${record.customerId}:${record.transactionId}')
          .toSet()
          .length,
      returningCustomerIds: transactionIdsByCustomer.entries
          .where((entry) => entry.value.length > 1)
          .map((entry) => entry.key)
          .toSet(),
      sourceAvailable: records.sourceAvailable,
    );
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.database});

  final CustomerDatabase? database;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Bookshop Customers',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: _terracotta,
          primary: _terracotta,
          secondary: _beige,
          surface: Colors.white,
        ),
        scaffoldBackgroundColor: _cream,
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: _coffee,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: _beige),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: _beige),
          ),
        ),
      ),
      home: CustomerDashboardPage(
        database: database ?? CustomerDatabase.instance,
      ),
    );
  }
}

class CustomerDashboardPage extends StatefulWidget {
  const CustomerDashboardPage({super.key, required this.database});

  final CustomerDatabase database;

  @override
  State<CustomerDashboardPage> createState() => _CustomerDashboardPageState();
}

class _CustomerDashboardPageState extends State<CustomerDashboardPage> {
  CustomerDashboardData? _data;
  Object? _loadError;
  bool _isLoading = true;
  String _searchQuery = '';
  String _filter = 'all';

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final data = await widget.database.loadDashboardData();
      if (!mounted) return;
      setState(() {
        _data = data;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = error;
        _isLoading = false;
      });
    }
  }

  List<Customer> _visibleCustomers(CustomerDashboardData data) {
    final query = _searchQuery.trim().toLowerCase();
    return data.customers.where((customer) {
      final matchesSearch =
          query.isEmpty ||
          customer.displayId.toLowerCase().contains(query) ||
          customer.name.toLowerCase().contains(query) ||
          customer.email.toLowerCase().contains(query) ||
          customer.phone.toLowerCase().contains(query);
      final matchesFilter = switch (_filter) {
        'new' =>
          customer.registrationDate.year == DateTime.now().year &&
              customer.registrationDate.month == DateTime.now().month,
        'year' => customer.registrationDate.year == DateTime.now().year,
        'returning' => data.returningCustomerIds.contains(customer.id),
        _ => true,
      };
      return matchesSearch && matchesFilter;
    }).toList();
  }

  Future<void> _openCustomerForm({Customer? customer}) async {
    final savedCustomer = await showDialog<Customer>(
      context: context,
      builder: (context) =>
          CustomerFormDialog(database: widget.database, customer: customer),
    );
    if (!mounted || savedCustomer == null) return;
    await _reload();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          customer == null
              ? 'Customer registered successfully: ${savedCustomer.displayId}'
              : 'Customer updated successfully.',
        ),
        backgroundColor: _olive,
      ),
    );
  }

  Future<void> _viewCustomer(Customer customer) async {
    final deleted = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) =>
            CustomerProfilePage(database: widget.database, customer: customer),
      ),
    );
    if (!mounted) return;
    if (deleted == true) {
      await _reload();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Customer deleted.')));
    } else {
      await _reload();
    }
  }

  Future<void> _confirmDelete(Customer customer) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete customer?'),
        content: Text(
          'This will permanently delete ${customer.name}. '
          'Customers with purchase history cannot be deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _terracotta),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.database.deleteCustomer(customer.id);
      await _reload();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Customer deleted.')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete customer: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 900;
        return Scaffold(
          drawer: compact ? _buildSidebar(context, drawer: true) : null,
          appBar: compact
              ? AppBar(
                  title: const Text('Customers'),
                  actions: [_buildNotifications(), _buildProfile()],
                  bottom: PreferredSize(
                    preferredSize: const Size.fromHeight(64),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                      child: TextField(
                        onChanged: (value) =>
                            setState(() => _searchQuery = value),
                        decoration: const InputDecoration(
                          hintText: 'Search ID, name or email...',
                          prefixIcon: Icon(Icons.search),
                          isDense: true,
                        ),
                      ),
                    ),
                  ),
                )
              : null,
          body: Row(
            children: [
              if (!compact) SizedBox(width: 248, child: _buildSidebar(context)),
              Expanded(
                child: Column(
                  children: [
                    if (!compact) _buildTopBar(),
                    Expanded(
                      child: _buildContent(
                        compact: compact,
                        constraints: constraints,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSidebar(BuildContext context, {bool drawer = false}) {
    const items = [
      (label: 'Dashboard', icon: Icons.dashboard_outlined),
      (label: 'Books', icon: Icons.menu_book_outlined),
      (label: 'Categories', icon: Icons.category_outlined),
      (label: 'Customers', icon: Icons.people_outline),
      (label: 'Orders', icon: Icons.shopping_bag_outlined),
      (label: 'Sales Reports', icon: Icons.bar_chart_outlined),
      (label: 'Customer Reports', icon: Icons.groups_outlined),
      (label: 'Settings', icon: Icons.settings_outlined),
    ];
    return Drawer(
      backgroundColor: _coffee,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 24, 16, 28),
              child: Row(
                children: [
                  const Icon(Icons.local_library, color: _beige, size: 30),
                  const SizedBox(width: 12),
                  Text(
                    'PAPER & INK',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            for (final item in items)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 3,
                ),
                child: ListTile(
                  leading: Icon(
                    item.icon,
                    color: item.label == 'Customers' ? _coffee : _beige,
                  ),
                  title: Text(
                    item.label,
                    style: TextStyle(
                      color: item.label == 'Customers' ? _coffee : Colors.white,
                      fontWeight: item.label == 'Customers'
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                  selected: item.label == 'Customers',
                  selectedTileColor: _beige,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  onTap: () {
                    if (drawer) Navigator.pop(context);
                    if (item.label == 'Customer Reports') {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) =>
                              CustomerReportsPage(database: widget.database),
                        ),
                      );
                    } else if (item.label != 'Customers') {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            '${item.label} is outside the Customers module.',
                          ),
                        ),
                      );
                    }
                  },
                ),
              ),
            const Spacer(),
            const Padding(
              padding: EdgeInsets.all(20),
              child: Text(
                'BOOKSTORE MANAGEMENT',
                style: TextStyle(
                  color: _beige,
                  fontSize: 10,
                  letterSpacing: 1.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Container(
      height: 82,
      padding: const EdgeInsets.symmetric(horizontal: 28),
      color: Colors.white,
      child: Row(
        children: [
          Expanded(
            child: TextField(
              onChanged: (value) => setState(() => _searchQuery = value),
              decoration: const InputDecoration(
                hintText: 'Search customers...',
                prefixIcon: Icon(Icons.search),
                isDense: true,
              ),
            ),
          ),
          const SizedBox(width: 18),
          _buildNotifications(),
          const SizedBox(width: 14),
          _buildProfile(),
        ],
      ),
    );
  }

  Widget _buildNotifications() {
    return IconButton(
      tooltip: 'Notifications',
      onPressed: () {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('No new notifications.')));
      },
      icon: const Badge(
        smallSize: 8,
        child: Icon(Icons.notifications_none, color: _coffee),
      ),
    );
  }

  Widget _buildProfile() {
    return const Padding(
      padding: EdgeInsets.only(left: 8, right: 12),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 17,
            backgroundColor: _beige,
            child: Icon(Icons.person, color: _coffee, size: 19),
          ),
          SizedBox(width: 9),
          Text(
            'Account',
            style: TextStyle(color: _coffee, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _buildContent({
    required bool compact,
    required BoxConstraints constraints,
  }) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_loadError != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Could not load customer records.'),
            const SizedBox(height: 8),
            TextButton(onPressed: _reload, child: const Text('Try again')),
          ],
        ),
      );
    }

    final data = _data!;
    final visibleCustomers = _visibleCustomers(data);
    final cardColumns = compact
        ? 1
        : constraints.maxWidth > 1250
        ? 4
        : 2;
    return RefreshIndicator(
      onRefresh: _reload,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.all(compact ? 16 : 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Customers',
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(
                              color: _coffee,
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Manage your bookstore customer relationships.',
                        style: TextStyle(color: Colors.black54),
                      ),
                    ],
                  ),
                ),
                FilledButton.icon(
                  onPressed: () => _openCustomerForm(),
                  icon: const Icon(Icons.person_add_alt_1),
                  label: Text(compact ? 'Add' : 'Add Customer'),
                  style: FilledButton.styleFrom(
                    backgroundColor: _terracotta,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 14,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            _buildStatistics(data, cardColumns),
            const SizedBox(height: 20),
            _buildRegistrationChart(data),
            const SizedBox(height: 20),
            _buildCustomerTable(visibleCustomers, compact),
          ],
        ),
      ),
    );
  }

  Widget _buildStatistics(CustomerDashboardData data, int columns) {
    final stats = [
      (
        title: 'Total Customers',
        value: '${data.totalCustomers}',
        icon: Icons.people_alt_outlined,
        color: _terracotta,
        subtitle: 'Registered customers',
      ),
      (
        title: 'New Customers',
        value: '${data.newCustomers}',
        icon: Icons.person_add_alt,
        color: _olive,
        subtitle: 'Joined this month',
      ),
      (
        title: 'Returning Customers',
        value: data.purchaseSourceAvailable
            ? '${data.returningCustomers}'
            : '—',
        icon: Icons.repeat,
        color: _terracotta,
        subtitle: data.purchaseSourceAvailable
            ? 'Based on order history'
            : 'Order history unavailable',
      ),
      (
        title: 'Total Customer Purchases',
        value: data.purchaseSourceAvailable ? '${data.totalPurchases}' : '—',
        icon: Icons.shopping_bag_outlined,
        color: _olive,
        subtitle: data.purchaseSourceAvailable
            ? 'Recorded orders'
            : 'No transaction table found',
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth = (constraints.maxWidth - (columns - 1) * 14) / columns;
        return Wrap(
          spacing: 14,
          runSpacing: 14,
          children: [
            for (final stat in stats)
              SizedBox(
                width: cardWidth,
                child: _DashboardStatCard(
                  title: stat.title,
                  value: stat.value,
                  icon: stat.icon,
                  color: stat.color,
                  subtitle: stat.subtitle,
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildRegistrationChart(CustomerDashboardData data) {
    final maxValue = data.monthlyRegistrations.fold<int>(
      0,
      (maximum, value) => value > maximum ? value : maximum,
    );
    final now = DateTime.now();
    return _WhiteCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Customer Overview',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(color: _coffee, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          const Text(
            'New registrations over the last six months',
            style: TextStyle(color: Colors.black54),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 150,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (
                  var index = 0;
                  index < data.monthlyRegistrations.length;
                  index++
                )
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 7),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text('${data.monthlyRegistrations[index]}'),
                          const SizedBox(height: 6),
                          Container(
                            height: maxValue == 0
                                ? 8
                                : 92 *
                                      data.monthlyRegistrations[index] /
                                      maxValue,
                            decoration: BoxDecoration(
                              color: _terracotta.withValues(alpha: 0.85),
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _monthLabel(
                              DateTime(now.year, now.month - 5 + index),
                            ),
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.black54,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCustomerTable(List<Customer> customers, bool compact) {
    return _WhiteCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Customer Records',
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(color: _coffee, fontWeight: FontWeight.bold),
                  ),
                ),
                SizedBox(
                  width: compact ? 155 : 205,
                  child: DropdownButtonFormField<String>(
                    initialValue: _filter,
                    decoration: const InputDecoration(
                      labelText: 'Filter',
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'all',
                        child: Text('All customers'),
                      ),
                      DropdownMenuItem(
                        value: 'new',
                        child: Text('New this month'),
                      ),
                      DropdownMenuItem(
                        value: 'year',
                        child: Text('Registered this year'),
                      ),
                      DropdownMenuItem(
                        value: 'returning',
                        child: Text('Returning'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) setState(() => _filter = value);
                    },
                  ),
                ),
              ],
            ),
          ),
          if (customers.isEmpty)
            Padding(
              padding: const EdgeInsets.all(36),
              child: Column(
                children: [
                  Icon(Icons.people_outline, size: 42, color: _beige),
                  const SizedBox(height: 10),
                  Text(
                    _data!.customers.isEmpty
                        ? 'No customers have been registered yet.'
                        : 'No customers match your search or filter.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.black54),
                  ),
                  if (_data!.customers.isEmpty) ...[
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () => _openCustomerForm(),
                      icon: const Icon(Icons.person_add_alt_1),
                      label: const Text('Add your first customer'),
                    ),
                  ],
                ],
              ),
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowColor: WidgetStateProperty.all(
                  _cream.withValues(alpha: 0.9),
                ),
                columns: const [
                  DataColumn(label: Text('Customer ID')),
                  DataColumn(label: Text('Full Name')),
                  DataColumn(label: Text('Email Address')),
                  DataColumn(label: Text('Phone Number')),
                  DataColumn(label: Text('Registration Date')),
                  DataColumn(label: Text('Actions')),
                ],
                rows: customers.map(_customerRow).toList(),
              ),
            ),
        ],
      ),
    );
  }

  DataRow _customerRow(Customer customer) {
    return DataRow(
      cells: [
        DataCell(Text(customer.displayId)),
        DataCell(Text(customer.name)),
        DataCell(Text(customer.email)),
        DataCell(Text(customer.phone)),
        DataCell(Text(_formatDate(customer.registrationDate))),
        DataCell(
          PopupMenuButton<String>(
            tooltip: 'Customer actions',
            onSelected: (action) {
              switch (action) {
                case 'view':
                  _viewCustomer(customer);
                case 'edit':
                  _openCustomerForm(customer: customer);
                case 'delete':
                  _confirmDelete(customer);
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'view', child: Text('View Profile')),
              PopupMenuItem(value: 'edit', child: Text('Edit')),
              PopupMenuItem(value: 'delete', child: Text('Delete')),
            ],
          ),
        ),
      ],
    );
  }
}

class CustomerReportsPage extends StatefulWidget {
  const CustomerReportsPage({super.key, required this.database});

  final CustomerDatabase database;

  @override
  State<CustomerReportsPage> createState() => _CustomerReportsPageState();
}

class _CustomerReportsPageState extends State<CustomerReportsPage> {
  late DateTime _startDate;
  late DateTime _endDate;
  String _range = 'monthly';
  String _customGranularity = 'daily';
  late Future<CustomerReportData> _report;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _startDate = DateTime(now.year, now.month);
    _endDate = DateTime(now.year, now.month, now.day);
    _report = _loadReport();
  }

  Future<CustomerReportData> _loadReport() {
    return widget.database.loadCustomerReport(
      startDate: _startDate,
      endDate: _endDate,
      period: _range == 'custom' ? _customGranularity : _range,
    );
  }

  void _refresh() {
    setState(() => _report = _loadReport());
  }

  void _selectRange(String range) {
    final now = DateTime.now();
    setState(() {
      _range = range;
      if (range == 'daily') {
        _startDate = DateTime(now.year, now.month, now.day);
        _endDate = _startDate;
      } else if (range == 'weekly') {
        _endDate = DateTime(now.year, now.month, now.day);
        _startDate = _endDate.subtract(
          Duration(days: _endDate.weekday - DateTime.monday),
        );
      } else if (range == 'monthly') {
        _startDate = DateTime(now.year, now.month);
        _endDate = DateTime(now.year, now.month, now.day);
      }
      _report = _loadReport();
    });
  }

  Future<void> _selectDate({required bool start}) async {
    final selected = await showDatePicker(
      context: context,
      initialDate: start ? _startDate : _endDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (selected == null || !mounted) return;
    setState(() {
      if (start) {
        _startDate = selected;
        if (_endDate.isBefore(selected)) _endDate = selected;
      } else {
        _endDate = selected;
        if (_startDate.isAfter(selected)) _startDate = selected;
      }
      _report = _loadReport();
    });
  }

  Future<void> _export(CustomerReportData data) async {
    final rows = <List<String>>[
      ['Metric', 'Value'],
      ['Total registered customers', '${data.totalRegistered}'],
      ['New registrations', '${data.newRegistrations}'],
      [
        'Returning customers',
        data.purchaseSourceAvailable ? '${data.returningCustomers}' : '',
      ],
      [
        'Total purchases',
        data.purchaseSourceAvailable ? '${data.totalPurchases}' : '',
      ],
      [
        'Total sales',
        data.purchaseSourceAvailable && data.salesAvailable
            ? data.totalSales.toStringAsFixed(2)
            : '',
      ],
      [],
      ['Top customers', 'Purchases', 'Sales'],
      if (data.salesAvailable)
        ...data.topCustomers.map(
          (customer) => [
            customer.name,
            '${customer.purchases}',
            customer.amount.toStringAsFixed(2),
          ],
        ),
      [],
      ['Period', 'Registrations', 'Sales'],
      for (final key in {
        ...data.registrationsByPeriod.keys,
        ...data.salesByPeriod.keys,
      })
        [
          key,
          '${data.registrationsByPeriod[key] ?? 0}',
          data.salesAvailable
              ? (data.salesByPeriod[key] ?? 0).toStringAsFixed(2)
              : '',
        ],
    ];
    String quote(String value) => '"${value.replaceAll('"', '""')}"';
    final csv = rows.map((row) => row.map(quote).join(',')).join('\n');
    await Clipboard.setData(ClipboardData(text: csv));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Customer report CSV copied to clipboard.')),
    );
  }

  Future<void> _printReport(CustomerReportData data) async {
    final document = pw.Document();
    final summaryRows = <List<String>>[
      ['Metric', 'Value'],
      ['Total registered customers', '${data.totalRegistered}'],
      ['New registrations', '${data.newRegistrations}'],
      [
        'Returning customers',
        data.purchaseSourceAvailable
            ? '${data.returningCustomers}'
            : 'Unavailable',
      ],
      [
        'Total purchases',
        data.purchaseSourceAvailable ? '${data.totalPurchases}' : 'Unavailable',
      ],
      [
        'Total sales',
        data.purchaseSourceAvailable && data.salesAvailable
            ? _formatCurrency(data.totalSales)
            : 'Unavailable',
      ],
    ];
    final topCustomerRows = <List<String>>[
      ['Customer', 'Purchases', 'Sales'],
      if (data.salesAvailable)
        ...data.topCustomers.map(
          (customer) => [
            customer.name,
            '${customer.purchases}',
            _formatCurrency(customer.amount),
          ],
        ),
    ];
    final periodRows = <List<String>>[
      ['Period', 'Registrations', 'Sales'],
      for (final key in {
        ...data.registrationsByPeriod.keys,
        ...data.salesByPeriod.keys,
      })
        [
          key,
          '${data.registrationsByPeriod[key] ?? 0}',
          data.salesAvailable
              ? _formatCurrency(data.salesByPeriod[key] ?? 0)
              : 'Unavailable',
        ],
    ];

    document.addPage(
      pw.MultiPage(
        build: (context) => [
          pw.Text(
            'Customer Reports',
            style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          pw.Text(
            'Date range: ${_formatDate(_startDate)} - ${_formatDate(_endDate)}',
          ),
          pw.SizedBox(height: 20),
          pw.Text(
            'Summary',
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
          pw.TableHelper.fromTextArray(data: summaryRows),
          pw.SizedBox(height: 20),
          pw.Text(
            'Top Customers',
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
          pw.TableHelper.fromTextArray(data: topCustomerRows),
          pw.SizedBox(height: 20),
          pw.Text(
            'Report Trends',
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
          pw.TableHelper.fromTextArray(data: periodRows),
          if (!data.purchaseSourceAvailable)
            pw.Padding(
              padding: const pw.EdgeInsets.only(top: 14),
              child: pw.Text(
                'Purchase and sales data is unavailable because no linked '
                'orders or transactions table exists in the database.',
              ),
            ),
        ],
      ),
    );

    try {
      final printed = await Printing.layoutPdf(
        name: 'Customer Reports',
        onLayout: (_) => document.save(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            printed ? 'Report sent to print.' : 'Printing was cancelled.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not print customer report: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Customer Reports'),
        actions: [
          IconButton(
            tooltip: 'Refresh report',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
          ),
          FutureBuilder<CustomerReportData>(
            future: _report,
            builder: (context, snapshot) => IconButton(
              tooltip: 'Print report',
              onPressed: snapshot.hasData
                  ? () => _printReport(snapshot.data!)
                  : null,
              icon: const Icon(Icons.print_outlined),
            ),
          ),
          FutureBuilder<CustomerReportData>(
            future: _report,
            builder: (context, snapshot) => IconButton(
              tooltip: 'Copy report as CSV',
              onPressed: snapshot.hasData
                  ? () => _export(snapshot.data!)
                  : null,
              icon: const Icon(Icons.file_download_outlined),
            ),
          ),
        ],
      ),
      body: FutureBuilder<CustomerReportData>(
        future: _report,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Could not load customer reports: ${snapshot.error}'),
                  TextButton(onPressed: _refresh, child: const Text('Retry')),
                ],
              ),
            );
          }
          return _buildReport(snapshot.data!);
        },
      ),
    );
  }

  Widget _buildReport(CustomerReportData data) {
    final hasRegistrationData = data.registrationsByPeriod.isNotEmpty;
    final hasPurchaseData = data.salesByPeriod.isNotEmpty;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1320),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Customer Reports',
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(
                            color: _coffee,
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ),
                  SizedBox(
                    width: 180,
                    child: DropdownButtonFormField<String>(
                      initialValue: _range,
                      decoration: const InputDecoration(
                        labelText: 'Report range',
                      ),
                      items: const [
                        DropdownMenuItem(value: 'daily', child: Text('Daily')),
                        DropdownMenuItem(
                          value: 'weekly',
                          child: Text('Weekly'),
                        ),
                        DropdownMenuItem(
                          value: 'monthly',
                          child: Text('Monthly'),
                        ),
                        DropdownMenuItem(
                          value: 'custom',
                          child: Text('Custom'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) _selectRange(value);
                      },
                    ),
                  ),
                ],
              ),
              if (_range == 'custom') ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => _selectDate(start: true),
                      icon: const Icon(Icons.calendar_today_outlined),
                      label: Text('From ${_formatDate(_startDate)}'),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: _beige,
                        foregroundColor: _coffee,
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _selectDate(start: false),
                      icon: const Icon(Icons.calendar_today_outlined),
                      label: Text('To ${_formatDate(_endDate)}'),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: _beige,
                        foregroundColor: _coffee,
                      ),
                    ),
                    DropdownButton<String>(
                      value: _customGranularity,
                      items: const [
                        DropdownMenuItem(
                          value: 'daily',
                          child: Text('Group daily'),
                        ),
                        DropdownMenuItem(
                          value: 'weekly',
                          child: Text('Group weekly'),
                        ),
                        DropdownMenuItem(
                          value: 'monthly',
                          child: Text('Group monthly'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() {
                          _customGranularity = value;
                          _report = _loadReport();
                        });
                      },
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 8),
              Text(
                '${_formatDate(_startDate)} - ${_formatDate(_endDate)}',
                style: const TextStyle(color: Colors.black54),
              ),
              const SizedBox(height: 20),
              LayoutBuilder(
                builder: (context, constraints) {
                  final columns = constraints.maxWidth > 900 ? 5 : 2;
                  final width =
                      (constraints.maxWidth - 12 * (columns - 1)) / columns;
                  final metrics = [
                    _ReportMetricData(
                      'Total Registered Customers',
                      '${data.totalRegistered}',
                    ),
                    _ReportMetricData(
                      'New Customer Registrations',
                      '${data.newRegistrations}',
                    ),
                    _ReportMetricData(
                      'Returning Customers',
                      data.purchaseSourceAvailable
                          ? '${data.returningCustomers}'
                          : '—',
                    ),
                    _ReportMetricData(
                      'Total Customer Purchases',
                      data.purchaseSourceAvailable
                          ? '${data.totalPurchases}'
                          : '—',
                    ),
                    _ReportMetricData(
                      'Total Sales from Customer Purchases',
                      data.purchaseSourceAvailable && data.salesAvailable
                          ? _formatCurrency(data.totalSales)
                          : '—',
                    ),
                  ];
                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (final metric in metrics)
                        SizedBox(
                          width: width,
                          child: _ReportMetric(
                            label: metric.label,
                            value: metric.value,
                          ),
                        ),
                    ],
                  );
                },
              ),
              if (!data.purchaseSourceAvailable) ...[
                const SizedBox(height: 16),
                const _EmptyReportMessage(
                  message:
                      'Sales, purchase, and returning-customer reports are '
                      'unavailable because this database has no linked orders '
                      'or transactions table. No purchase values have been assumed.',
                ),
              ],
              const SizedBox(height: 20),
              _ReportBarChart(
                title: 'Customer Registration Report',
                subtitle: 'Registrations by $_groupLabel',
                values: data.registrationsByPeriod.map(
                  (key, value) => MapEntry(key, value.toDouble()),
                ),
                color: _terracotta,
                emptyMessage: 'No customer registrations in this date range.',
              ),
              const SizedBox(height: 16),
              _ReportBarChart(
                title: 'Customer Purchase Report',
                subtitle: 'Customer sales by $_groupLabel',
                values: data.salesAvailable
                    ? data.salesByPeriod
                    : const <String, double>{},
                color: _olive,
                emptyMessage: data.purchaseSourceAvailable
                    ? 'No sales data is available for this date range.'
                    : 'No customer purchases in this date range.',
                currency: true,
              ),
              const SizedBox(height: 16),
              _WhiteCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Top Customers',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: _coffee,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (!data.purchaseSourceAvailable ||
                        !data.salesAvailable ||
                        !hasPurchaseData)
                      const _EmptyReportMessage(
                        message:
                            'No complete customer purchase amounts are '
                            'available for this range.',
                      )
                    else
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          columns: const [
                            DataColumn(label: Text('Customer Name')),
                            DataColumn(label: Text('Purchases')),
                            DataColumn(label: Text('Purchase Amount')),
                          ],
                          rows: data.topCustomers
                              .map(
                                (customer) => DataRow(
                                  cells: [
                                    DataCell(Text(customer.name)),
                                    DataCell(Text('${customer.purchases}')),
                                    DataCell(
                                      Text(_formatCurrency(customer.amount)),
                                    ),
                                  ],
                                ),
                              )
                              .toList(),
                        ),
                      ),
                  ],
                ),
              ),
              if (!hasRegistrationData && !hasPurchaseData) ...[
                const SizedBox(height: 16),
                const _EmptyReportMessage(
                  message: 'No report data is available for this date range.',
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String get _groupLabel => switch (_range) {
    'daily' => 'day',
    'weekly' => 'week',
    'monthly' => 'month',
    _ => _customGranularity,
  };
}

class _ReportMetricData {
  const _ReportMetricData(this.label, this.value);

  final String label;
  final String value;
}

class CustomerProfilePage extends StatefulWidget {
  const CustomerProfilePage({
    super.key,
    required this.database,
    required this.customer,
  });

  final CustomerDatabase database;
  final Customer customer;

  @override
  State<CustomerProfilePage> createState() => _CustomerProfilePageState();
}

class _CustomerProfilePageState extends State<CustomerProfilePage> {
  late Customer _customer = widget.customer;
  late Future<CustomerPurchaseHistory> _purchaseHistory;
  String _purchaseSearch = '';
  String _purchaseDateFilter = 'all';

  @override
  void initState() {
    super.initState();
    _purchaseHistory = widget.database.loadCustomerPurchaseHistory(
      widget.customer.id,
    );
  }

  void _refreshPurchaseHistory() {
    setState(() {
      _purchaseHistory = widget.database.loadCustomerPurchaseHistory(
        _customer.id,
      );
    });
  }

  Future<void> _editCustomer() async {
    final updated = await showDialog<Customer>(
      context: context,
      builder: (context) =>
          CustomerFormDialog(database: widget.database, customer: _customer),
    );
    if (!mounted || updated == null) return;
    setState(() => _customer = updated);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Customer updated successfully.'),
        backgroundColor: _olive,
      ),
    );
  }

  Future<void> _deleteCustomer() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete customer?'),
        content: Text(
          'Delete ${_customer.name}? This cannot be undone. '
          'Customers with purchase history are protected.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _terracotta),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete Customer'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.database.deleteCustomer(_customer.id);
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not delete customer: $error'),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  Widget _profileField(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: _terracotta),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(color: Colors.black54, fontSize: 13),
                ),
                const SizedBox(height: 4),
                SelectableText(
                  value,
                  style: const TextStyle(
                    color: _coffee,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPurchaseHistory() {
    return FutureBuilder<CustomerPurchaseHistory>(
      future: _purchaseHistory,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Could not load purchase history: ${snapshot.error}'),
              TextButton(
                onPressed: _refreshPurchaseHistory,
                child: const Text('Try again'),
              ),
            ],
          );
        }

        final history = snapshot.data!;
        final query = _purchaseSearch.trim().toLowerCase();
        final now = DateTime.now();
        final records = history.records.where((record) {
          final matchesSearch =
              query.isEmpty ||
              record.transactionId.toLowerCase().contains(query);
          final date = record.purchaseDate;
          final matchesDate = switch (_purchaseDateFilter) {
            '30days' =>
              date != null &&
                  date.isAfter(now.subtract(const Duration(days: 30))),
            'year' => date != null && date.year == now.year,
            _ => true,
          };
          return matchesSearch && matchesDate;
        }).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Purchase History',
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(color: _coffee, fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  tooltip: 'Refresh purchase history',
                  onPressed: _refreshPurchaseHistory,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _ReportMetric(
                  label: 'Purchases',
                  value: '${history.totalPurchases}',
                ),
                _ReportMetric(
                  label: 'Total purchase amount',
                  value: history.sourceAvailable && history.totalAmountAvailable
                      ? _formatCurrency(history.totalAmount)
                      : '—',
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                SizedBox(
                  width: 280,
                  child: TextField(
                    decoration: const InputDecoration(
                      labelText: 'Search transaction ID',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (value) =>
                        setState(() => _purchaseSearch = value),
                  ),
                ),
                SizedBox(
                  width: 190,
                  child: DropdownButtonFormField<String>(
                    initialValue: _purchaseDateFilter,
                    decoration: const InputDecoration(labelText: 'Date filter'),
                    items: const [
                      DropdownMenuItem(value: 'all', child: Text('All dates')),
                      DropdownMenuItem(
                        value: '30days',
                        child: Text('Last 30 days'),
                      ),
                      DropdownMenuItem(value: 'year', child: Text('This year')),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _purchaseDateFilter = value);
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (!history.sourceAvailable)
              const _EmptyReportMessage(
                message:
                    'Purchase history is unavailable because this database '
                    'has no linked orders or transactions table.',
              )
            else if (records.isEmpty)
              _EmptyReportMessage(
                message: history.records.isEmpty
                    ? 'This customer has no purchase history.'
                    : 'No transactions match the current search or date filter.',
              )
            else
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columns: const [
                    DataColumn(label: Text('Transaction ID')),
                    DataColumn(label: Text('Book Title')),
                    DataColumn(label: Text('Quantity')),
                    DataColumn(label: Text('Purchase Date')),
                    DataColumn(label: Text('Total Amount')),
                  ],
                  rows: records
                      .map(
                        (record) => DataRow(
                          cells: [
                            DataCell(Text(record.transactionId)),
                            DataCell(
                              Text(record.bookTitle ?? 'Title unavailable'),
                            ),
                            DataCell(Text('${record.quantity ?? '—'}')),
                            DataCell(
                              Text(
                                record.purchaseDate == null
                                    ? '—'
                                    : _formatDate(record.purchaseDate!),
                              ),
                            ),
                            DataCell(
                              Text(
                                record.totalAmount == null
                                    ? '—'
                                    : _formatCurrency(record.totalAmount!),
                              ),
                            ),
                          ],
                        ),
                      )
                      .toList(),
                ),
              ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Customer Profile')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: _WhiteCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const CircleAvatar(
                        radius: 28,
                        backgroundColor: _beige,
                        child: Icon(Icons.person, color: _coffee, size: 30),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _customer.name,
                              style: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(
                                    color: _coffee,
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                            Text(
                              _customer.displayId,
                              style: const TextStyle(color: Colors.black54),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 32),
                  _profileField(
                    'Customer ID',
                    _customer.displayId,
                    Icons.badge_outlined,
                  ),
                  _profileField(
                    'Full Name',
                    _customer.name,
                    Icons.person_outline,
                  ),
                  _profileField(
                    'Email Address',
                    _customer.email,
                    Icons.email_outlined,
                  ),
                  _profileField(
                    'Phone Number',
                    _customer.phone,
                    Icons.phone_outlined,
                  ),
                  _profileField(
                    'Complete Address',
                    _customer.address,
                    Icons.home_outlined,
                  ),
                  _profileField(
                    'Registration Date',
                    _formatDate(_customer.registrationDate),
                    Icons.calendar_today_outlined,
                  ),
                  const Divider(height: 32),
                  _buildPurchaseHistory(),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    alignment: WrapAlignment.end,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _deleteCustomer,
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('Delete Customer'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _terracotta,
                          side: const BorderSide(color: _terracotta),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 14,
                          ),
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: _editCustomer,
                        icon: const Icon(Icons.edit_outlined),
                        label: const Text('Edit Customer'),
                        style: FilledButton.styleFrom(
                          backgroundColor: _terracotta,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class CustomerFormDialog extends StatefulWidget {
  const CustomerFormDialog({super.key, required this.database, this.customer});

  final CustomerDatabase database;
  final Customer? customer;

  @override
  State<CustomerFormDialog> createState() => _CustomerFormDialogState();
}

class _CustomerFormDialogState extends State<CustomerFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late final TextEditingController _addressController;
  bool _isSaving = false;

  bool get _isEditing => widget.customer != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.customer?.name ?? '');
    _emailController = TextEditingController(
      text: widget.customer?.email ?? '',
    );
    _phoneController = TextEditingController(
      text: widget.customer?.phone ?? '',
    );
    _addressController = TextEditingController(
      text: widget.customer?.address ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  String? _required(String? value, String label) {
    if (value == null || value.trim().isEmpty) return '$label is required.';
    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      final customer = widget.customer;
      final saved = customer == null
          ? await widget.database.addCustomer(
              name: _nameController.text,
              email: _emailController.text,
              phone: _phoneController.text,
              address: _addressController.text,
            )
          : await widget.database.updateCustomer(
              id: customer.id,
              name: _nameController.text,
              email: _emailController.text,
              phone: _phoneController.text,
              address: _addressController.text,
            );
      if (mounted) Navigator.pop(context, saved);
    } on DuplicateCustomerEmailException catch (error) {
      _showError(error.toString());
    } catch (error) {
      _showError('Could not save customer: $error');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red.shade700),
    );
  }

  Widget _field({
    required String label,
    required TextEditingController controller,
    required String keyName,
    required IconData icon,
    TextInputType? keyboardType,
    int maxLines = 1,
  }) {
    return TextFormField(
      key: Key(keyName),
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
      validator: (value) {
        final error = _required(value, label);
        if (error != null) return error;
        if (label == 'Email Address' &&
            !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value!.trim())) {
          return 'Enter a valid email address.';
        }
        if (label == 'Phone Number' &&
            !RegExp(r'^[0-9+\-()\s]{7,20}$').hasMatch(value!.trim())) {
          return 'Enter a valid phone number.';
        }
        return null;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final customer = widget.customer;
    final registrationDate = customer?.registrationDate ?? DateTime.now();
    return AlertDialog(
      title: Text(_isEditing ? 'Edit Customer' : 'Add Customer'),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Customer ID',
                    prefixIcon: Icon(Icons.badge_outlined),
                  ),
                  child: Text(
                    customer?.displayId ?? 'Generated automatically on save',
                  ),
                ),
                const SizedBox(height: 14),
                _field(
                  label: 'Full Name',
                  controller: _nameController,
                  keyName: 'customer-name-field',
                  icon: Icons.person_outline,
                ),
                const SizedBox(height: 14),
                _field(
                  label: 'Email Address',
                  controller: _emailController,
                  keyName: 'customer-email-field',
                  icon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 14),
                _field(
                  label: 'Phone Number',
                  controller: _phoneController,
                  keyName: 'customer-phone-field',
                  icon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 14),
                _field(
                  label: 'Complete Address',
                  controller: _addressController,
                  keyName: 'customer-address-field',
                  icon: Icons.home_outlined,
                  keyboardType: TextInputType.streetAddress,
                  maxLines: 2,
                ),
                const SizedBox(height: 14),
                InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Registration Date',
                    prefixIcon: Icon(Icons.calendar_today_outlined),
                  ),
                  child: Text(_formatDate(registrationDate)),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton.icon(
          key: const Key('save-customer-button'),
          onPressed: _isSaving ? null : _save,
          icon: _isSaving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.save_outlined),
          label: Text(_isSaving ? 'Saving...' : 'Save Customer'),
          style: FilledButton.styleFrom(
            backgroundColor: _terracotta,
            foregroundColor: Colors.white,
          ),
        ),
      ],
    );
  }
}

class _DashboardStatCard extends StatelessWidget {
  const _DashboardStatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.subtitle,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return _WhiteCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: _coffee,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              CircleAvatar(
                radius: 19,
                backgroundColor: color.withValues(alpha: 0.12),
                child: Icon(icon, size: 20, color: color),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            value,
            style: Theme.of(context).textTheme.headlineMedium
                ?.copyWith(color: _coffee, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(fontSize: 12, color: Colors.black54),
          ),
        ],
      ),
    );
  }
}

class _WhiteCard extends StatelessWidget {
  const _WhiteCard({
    required this.child,
    this.padding = const EdgeInsets.all(20),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      color: Colors.white,
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(padding: padding, child: child),
    );
  }
}

class _ReportMetric extends StatelessWidget {
  const _ReportMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return _WhiteCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.black54)),
          const SizedBox(height: 10),
          Text(
            value,
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(color: _coffee, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}

class _EmptyReportMessage extends StatelessWidget {
  const _EmptyReportMessage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _cream,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(color: _coffee),
      ),
    );
  }
}

class _ReportBarChart extends StatelessWidget {
  const _ReportBarChart({
    required this.title,
    required this.subtitle,
    required this.values,
    required this.color,
    required this.emptyMessage,
    this.currency = false,
  });

  final String title;
  final String subtitle;
  final Map<String, double> values;
  final Color color;
  final String emptyMessage;
  final bool currency;

  @override
  Widget build(BuildContext context) {
    final entries = values.entries.toList()
      ..sort((first, second) => first.key.compareTo(second.key));
    final maximum = entries.fold<double>(
      0,
      (maxValue, entry) => entry.value > maxValue ? entry.value : maxValue,
    );
    return _WhiteCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(color: _coffee, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(subtitle, style: const TextStyle(color: Colors.black54)),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                currency ? 'Sales amount' : 'Customer registrations',
                style: const TextStyle(fontSize: 12, color: Colors.black54),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (entries.isEmpty)
            _EmptyReportMessage(message: emptyMessage)
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                height: 180,
                width: entries.length * 82.0,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final entry in entries)
                      SizedBox(
                        width: 82,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text(
                                currency
                                    ? _formatCurrency(entry.value)
                                    : entry.value.toStringAsFixed(0),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: _coffee,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Container(
                                height: maximum <= 0
                                    ? 8
                                    : 92 * entry.value / maximum,
                                decoration: BoxDecoration(
                                  color: color.withValues(alpha: 0.88),
                                  borderRadius: BorderRadius.circular(7),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                entry.key,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: Colors.black54,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

String _formatCurrency(double amount) => '\$${amount.toStringAsFixed(2)}';

String _formatDate(DateTime date) {
  return '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year}';
}

String _monthLabel(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return months[date.month - 1];
}
