import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

const coffee = Color(0xFF3B2923);
const cream = Color(0xFFFFF9F0);
const terracotta = Color(0xFFA66A45);
const beige = Color(0xFFEADBC8);
const olive = Color(0xFF6B705C);
const muted = Color(0xFF8C8179);

void main() => runApp(const BookTrackApp());

class BookTrackApp extends StatelessWidget {
  const BookTrackApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'BookTrack',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: cream,
      colorScheme: ColorScheme.fromSeed(
        seedColor: terracotta,
        primary: terracotta,
        secondary: olive,
        surface: Colors.white,
      ),
      fontFamily: 'Arial',
      appBarTheme: const AppBarTheme(
        backgroundColor: cream,
        foregroundColor: coffee,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFFFFCF7),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: beige),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: beige),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: terracotta, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 13,
        ),
      ),
    ),
    home: const BookTrackHome(),
  );
}

class Book {
  Book({
    required this.id,
    required this.title,
    required this.author,
    required this.category,
    required this.isbn,
    required this.publisher,
    required this.year,
    required this.quantity,
    required this.added,
    this.borrowed = 0,
  });

  final String id;
  String title;
  String author;
  String category;
  String isbn;
  String publisher;
  int year;
  int quantity;
  int borrowed;
  String added;
  int get available => quantity - borrowed;
  String get status => available == 0
      ? 'Unavailable'
      : available <= 2
      ? 'Low stock'
      : 'Available';

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'author': author,
    'category': category,
    'isbn': isbn,
    'publisher': publisher,
    'year': year,
    'quantity': quantity,
    'borrowed': borrowed,
    'added': added,
  };

  factory Book.fromJson(Map<String, dynamic> json) => Book(
    id: json['id'] as String,
    title: json['title'] as String,
    author: json['author'] as String,
    category: json['category'] as String,
    isbn: json['isbn'] as String,
    publisher: json['publisher'] as String,
    year: json['year'] as int,
    quantity: json['quantity'] as int,
    borrowed: json['borrowed'] as int? ?? 0,
    added: json['added'] as String,
  );
}

class Loan {
  Loan({
    required this.id,
    required this.bookId,
    required this.borrower,
    required this.phone,
    required this.borrowedOn,
    required this.dueOn,
    this.returnedOn,
  });

  final String id;
  final String bookId;
  String borrower;
  String phone;
  String borrowedOn;
  String dueOn;
  String? returnedOn;
  bool get returned => returnedOn != null;
  bool get overdue =>
      !returned && DateTime.parse(dueOn).isBefore(DateTime.now());

  Map<String, dynamic> toJson() => {
    'id': id,
    'bookId': bookId,
    'borrower': borrower,
    'phone': phone,
    'borrowedOn': borrowedOn,
    'dueOn': dueOn,
    'returnedOn': returnedOn,
  };

  factory Loan.fromJson(Map<String, dynamic> json) => Loan(
    id: json['id'] as String,
    bookId: json['bookId'] as String,
    borrower: json['borrower'] as String,
    phone: json['phone'] as String,
    borrowedOn: json['borrowedOn'] as String,
    dueOn: json['dueOn'] as String,
    returnedOn: json['returnedOn'] as String?,
  );
}

class LibraryTransaction {
  LibraryTransaction({
    required this.id,
    required this.bookId,
    required this.borrower,
    required this.type,
    required this.date,
    required this.status,
    this.quantity = 1,
  });

  final String id;
  final String bookId;
  final String borrower;
  final String type;
  final String date;
  final String status;
  final int quantity;

  Map<String, dynamic> toJson() => {
    'id': id,
    'bookId': bookId,
    'borrower': borrower,
    'type': type,
    'date': date,
    'status': status,
    'quantity': quantity,
  };

  factory LibraryTransaction.fromJson(Map<String, dynamic> json) =>
      LibraryTransaction(
        id: json['id'] as String,
        bookId: json['bookId'] as String,
        borrower: json['borrower'] as String,
        type: json['type'] as String,
        date: json['date'] as String,
        status: json['status'] as String,
        quantity: json['quantity'] as int? ?? 1,
      );
}

class BookTrackHome extends StatefulWidget {
  const BookTrackHome({super.key});

  @override
  State<BookTrackHome> createState() => _BookTrackHomeState();
}

class _BookTrackHomeState extends State<BookTrackHome> {
  final sections = const [
    ('Dashboard', Icons.space_dashboard_outlined),
    ('Book Inventory', Icons.menu_book_outlined),
    ('Categories', Icons.category_outlined),
    ('Borrowed Books', Icons.bookmark_border),
    ('Returned Books', Icons.assignment_return_outlined),
    ('Transactions', Icons.receipt_long_outlined),
    ('Reports', Icons.bar_chart_outlined),
    ('Settings', Icons.settings_outlined),
  ];
  final books = <Book>[];
  final loans = <Loan>[];
  final transactions = <LibraryTransaction>[];
  final categories = <String>[];
  int selected = 0;
  int lowStockThreshold = 3;
  String adminName = 'Library Admin';
  String adminEmail = 'admin@booktrack.local';
  bool loading = true;
  String query = '';
  String categoryFilter = 'All categories';
  String availabilityFilter = 'All status';
  String transactionFilter = 'All types';
  String transactionSort = 'Newest first';
  String reportPeriod = 'All time';
  String sortBy = 'Recently added';
  String borrowerQuery = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedBooks = prefs.getString('booktrack.books');
      final savedLoans = prefs.getString('booktrack.loans');
      final savedTransactions = prefs.getString('booktrack.transactions');
      final savedCategories = prefs.getString('booktrack.categories');
      if (savedBooks == null) {
        _seedData();
        await _save();
      } else {
        books
          ..clear()
          ..addAll(
            (jsonDecode(savedBooks) as List<dynamic>).map(
              (item) => Book.fromJson(item as Map<String, dynamic>),
            ),
          );
        loans
          ..clear()
          ..addAll(
            savedLoans == null
                ? <Loan>[]
                : (jsonDecode(savedLoans) as List<dynamic>).map(
                    (item) => Loan.fromJson(item as Map<String, dynamic>),
                  ),
          );
        transactions
          ..clear()
          ..addAll(
            savedTransactions == null
                ? loans.map(
                    (loan) => LibraryTransaction(
                      id: loan.id,
                      bookId: loan.bookId,
                      borrower: loan.borrower,
                      type: 'Borrow',
                      date: loan.borrowedOn,
                      status: loan.returned
                          ? 'Completed'
                          : loan.overdue
                          ? 'Overdue'
                          : 'Active',
                    ),
                  )
                : (jsonDecode(savedTransactions) as List<dynamic>).map(
                    (item) => LibraryTransaction.fromJson(
                      item as Map<String, dynamic>,
                    ),
                  ),
          );
        categories
          ..clear()
          ..addAll(
            savedCategories == null
                ? <String>[]
                : (jsonDecode(savedCategories) as List<dynamic>).cast<String>(),
          );
        lowStockThreshold = prefs.getInt('booktrack.threshold') ?? 3;
        adminName = prefs.getString('booktrack.adminName') ?? adminName;
        adminEmail = prefs.getString('booktrack.adminEmail') ?? adminEmail;
      }
      if (mounted) setState(() => loading = false);
    } catch (error) {
      if (mounted) {
        setState(() => loading = false);
        _notify('Could not load saved library data: $error', isError: true);
      }
    }
  }

  void _seedData() {
    categories.addAll([
      'Fiction',
      'Science',
      'Technology',
      'History',
      'Mathematics',
      'Programming',
      'Literature',
      'Reference Books',
    ]);
    books.addAll([
      Book(
        id: 'BK-1001',
        title: 'The Midnight Library',
        author: 'Matt Haig',
        category: 'Fiction',
        isbn: '9781786892737',
        publisher: 'Canongate',
        year: 2020,
        quantity: 12,
        borrowed: 1,
        added: _dateDaysAgo(0),
      ),
      Book(
        id: 'BK-1002',
        title: 'A Brief History of Time',
        author: 'Stephen Hawking',
        category: 'Science',
        isbn: '9780553380163',
        publisher: 'Bantam',
        year: 1988,
        quantity: 8,
        borrowed: 1,
        added: _dateDaysAgo(2),
      ),
      Book(
        id: 'BK-1003',
        title: 'Clean Code',
        author: 'Robert C. Martin',
        category: 'Programming',
        isbn: '9780132350884',
        publisher: 'Prentice Hall',
        year: 2008,
        quantity: 4,
        borrowed: 1,
        added: _dateDaysAgo(4),
      ),
      Book(
        id: 'BK-1004',
        title: 'Educated',
        author: 'Tara Westover',
        category: 'Literature',
        isbn: '9780399590504',
        publisher: 'Random House',
        year: 2018,
        quantity: 9,
        added: _dateDaysAgo(6),
      ),
      Book(
        id: 'BK-1005',
        title: 'The Design of Everyday Things',
        author: 'Don Norman',
        category: 'Technology',
        isbn: '9780465050659',
        publisher: 'Basic Books',
        year: 2013,
        quantity: 5,
        added: _dateDaysAgo(9),
      ),
    ]);
    loans.addAll([
      Loan(
        id: 'TR-2048',
        bookId: 'BK-1001',
        borrower: 'Olivia Bennett',
        phone: '(555) 010-2048',
        borrowedOn: _dateDaysAgo(2),
        dueOn: _dateDaysAhead(12),
      ),
      Loan(
        id: 'TR-2047',
        bookId: 'BK-1002',
        borrower: 'Ethan Carter',
        phone: '(555) 010-2047',
        borrowedOn: _dateDaysAgo(4),
        dueOn: _dateDaysAhead(10),
      ),
      Loan(
        id: 'TR-2046',
        bookId: 'BK-1003',
        borrower: 'Amelia Brooks',
        phone: '(555) 010-2046',
        borrowedOn: _dateDaysAgo(16),
        dueOn: _dateDaysAgo(2),
      ),
    ]);
    transactions.addAll(
      loans.map(
        (loan) => LibraryTransaction(
          id: loan.id,
          bookId: loan.bookId,
          borrower: loan.borrower,
          type: 'Borrow',
          date: loan.borrowedOn,
          status: loan.overdue ? 'Overdue' : 'Active',
        ),
      ),
    );
  }

  String _dateDaysAgo(int days) => DateTime.now()
      .subtract(Duration(days: days))
      .toIso8601String()
      .substring(0, 10);
  String _dateDaysAhead(int days) => DateTime.now()
      .add(Duration(days: days))
      .toIso8601String()
      .substring(0, 10);

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'booktrack.books',
      jsonEncode(books.map((book) => book.toJson()).toList()),
    );
    await prefs.setString(
      'booktrack.loans',
      jsonEncode(loans.map((loan) => loan.toJson()).toList()),
    );
    await prefs.setString(
      'booktrack.transactions',
      jsonEncode(
        transactions.map((transaction) => transaction.toJson()).toList(),
      ),
    );
    await prefs.setString('booktrack.categories', jsonEncode(categories));
    await prefs.setInt('booktrack.threshold', lowStockThreshold);
    await prefs.setString('booktrack.adminName', adminName);
    await prefs.setString('booktrack.adminEmail', adminEmail);
  }

  void _notify(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? coffee : olive,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  int get totalCopies => books.fold(0, (total, book) => total + book.quantity);
  int get availableCopies =>
      books.fold(0, (total, book) => total + book.available);
  int get borrowedCopies =>
      books.fold(0, (total, book) => total + book.borrowed);
  int get lowStockCount =>
      books.where((book) => book.available <= lowStockThreshold).length;
  int get activeLoans => loans.where((loan) => !loan.returned).length;
  int get overdueCount => loans.where((loan) => loan.overdue).length;
  Book? _bookFor(Loan loan) {
    return _bookById(loan.bookId);
  }

  Book? _bookById(String id) {
    for (final book in books) {
      if (book.id == id) return book;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: terracotta)),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final mobile = constraints.maxWidth < 760;
        return Scaffold(
          drawer: mobile ? Drawer(child: _sidebar(isDrawer: true)) : null,
          body: Row(
            children: [
              if (!mobile) SizedBox(width: 248, child: _sidebar()),
              Expanded(
                child: Column(
                  children: [
                    _topBar(mobile),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.fromLTRB(
                          mobile ? 18 : 34,
                          24,
                          mobile ? 18 : 34,
                          36,
                        ),
                        child: _pageContent(mobile),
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

  Widget _sidebar({bool isDrawer = false}) => Container(
    color: coffee,
    padding: const EdgeInsets.fromLTRB(17, 26, 17, 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 9, bottom: 30),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: terracotta,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.menu_book_rounded,
                  color: Colors.white,
                  size: 23,
                ),
              ),
              const SizedBox(width: 8),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'BookTrack',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -.4,
                    ),
                  ),
                  Text(
                    'LIBRARY MANAGER',
                    style: TextStyle(
                      color: Color(0xFFC9B8AC),
                      fontSize: 9,
                      letterSpacing: 1.4,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(left: 12, bottom: 10),
                  child: Text(
                    'WORKSPACE',
                    style: TextStyle(
                      color: Color(0xFFAA9689),
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
                ...List.generate(sections.length, (index) {
                  final item = sections[index];
                  final active = selected == index;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Material(
                      color: active ? terracotta : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () {
                          setState(() => selected = index);
                          if (isDrawer) Navigator.pop(context);
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 11,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                item.$2,
                                size: 18,
                                color: active
                                    ? Colors.white
                                    : const Color(0xFFD2C4BA),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  item.$1,
                                  style: TextStyle(
                                    color: active
                                        ? Colors.white
                                        : const Color(0xFFE7DDD6),
                                    fontWeight: active
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              if (item.$1 == 'Borrowed Books' &&
                                  activeLoans > 0)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: active
                                        ? Colors.white24
                                        : const Color(0xFF624A3E),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    '$activeLoans',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFF49352D),
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              const CircleAvatar(
                radius: 17,
                backgroundColor: beige,
                child: Icon(Icons.person_outline, color: coffee, size: 19),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      adminName,
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      'Administrator',
                      style: TextStyle(color: Color(0xFFC9B8AC), fontSize: 10),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Sign out',
                onPressed: () => _notify('Signed in as $adminName.'),
                icon: const Icon(
                  Icons.logout,
                  size: 17,
                  color: Color(0xFFD2C4BA),
                ),
                constraints: const BoxConstraints(),
                padding: EdgeInsets.zero,
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _topBar(bool mobile) => Container(
    height: 76,
    padding: EdgeInsets.symmetric(horizontal: mobile ? 16 : 34),
    decoration: const BoxDecoration(
      color: cream,
      border: Border(bottom: BorderSide(color: Color(0xFFEFE5D9))),
    ),
    child: Row(
      children: [
        if (mobile)
          Builder(
            builder: (context) => IconButton(
              onPressed: () => Scaffold.of(context).openDrawer(),
              icon: const Icon(Icons.menu, color: coffee),
              tooltip: 'Open navigation',
            ),
          ),
        if (!mobile)
          Text(
            'Good morning, ${adminName.split(' ').first}',
            style: TextStyle(
              color: coffee,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        if (mobile)
          Expanded(
            child: Text(
              sections[selected].$1,
              style: const TextStyle(
                color: coffee,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        if (!mobile) const Spacer(),
        const Icon(Icons.calendar_today_outlined, size: 16, color: muted),
        const SizedBox(width: 8),
        Text(
          _displayDate(DateTime.now().toIso8601String().substring(0, 10)),
          style: const TextStyle(color: coffee, fontSize: 12),
        ),
        const SizedBox(width: 18),
        Stack(
          children: [
            IconButton(
              tooltip: 'Notifications',
              onPressed: () => _notify(
                overdueCount > 0
                    ? '$overdueCount overdue book${overdueCount == 1 ? '' : 's'} need attention.'
                    : 'You’re all caught up.',
              ),
              icon: const Icon(Icons.notifications_none_rounded, color: coffee),
            ),
            if (overdueCount > 0)
              Positioned(
                right: 8,
                top: 8,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: terracotta,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
        if (!mobile) const SizedBox(width: 6),
        if (!mobile)
          const CircleAvatar(
            radius: 17,
            backgroundColor: beige,
            child: Icon(Icons.person_outline, color: coffee, size: 19),
          ),
      ],
    ),
  );

  Widget _pageContent(bool mobile) {
    switch (selected) {
      case 0:
        return _dashboard(mobile);
      case 1:
        return _inventory(mobile);
      case 2:
        return _categoriesPage(mobile);
      case 3:
        return _loansPage(mobile, returned: false);
      case 4:
        return _loansPage(mobile, returned: true);
      case 5:
        return _transactionsPage(mobile);
      case 6:
        return _reportsPage(mobile);
      default:
        return _settingsPage(mobile);
    }
  }

  Widget _pageHeading(String title, String subtitle, {Widget? action}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 24),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: coffee,
                      fontSize: 25,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -.7,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    subtitle,
                    style: const TextStyle(color: muted, fontSize: 13),
                  ),
                ],
              ),
            ),
            ?action,
          ],
        ),
      );

  Widget _dashboard(bool mobile) {
    final stats = [
      (
        'Total books',
        '$totalCopies',
        'Copies in your collection',
        Icons.menu_book_outlined,
        terracotta,
      ),
      (
        'Available',
        '$availableCopies',
        'Ready to be borrowed',
        Icons.check_circle_outline,
        olive,
      ),
      (
        'Borrowed',
        '$borrowedCopies',
        'Currently with readers',
        Icons.bookmark_border,
        const Color(0xFF88745D),
      ),
      (
        'Low stock',
        '$lowStockCount',
        'At or below $lowStockThreshold copies',
        Icons.warning_amber_rounded,
        const Color(0xFFB17C52),
      ),
      (
        'Categories',
        '${categories.length}',
        'Organized collections',
        Icons.category_outlined,
        coffee,
      ),
    ];
    final recent = transactions.toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    final newBooks = books.toList()..sort((a, b) => b.added.compareTo(a.added));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _pageHeading(
          'Dashboard',
          'Here’s what’s happening in your library today.',
          action: _primaryButton(
            'Add a book',
            Icons.add,
            () => _showBookForm(),
          ),
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final count = constraints.maxWidth > 1100
                ? 5
                : constraints.maxWidth > 700
                ? 3
                : 2;
            final cardWidth = (constraints.maxWidth - (count - 1) * 14) / count;
            return Wrap(
              spacing: 14,
              runSpacing: 14,
              children: stats
                  .map(
                    (stat) => SizedBox(
                      width: cardWidth,
                      child: _statCard(
                        stat.$1,
                        stat.$2,
                        stat.$3,
                        stat.$4,
                        stat.$5,
                      ),
                    ),
                  )
                  .toList(),
            );
          },
        ),
        const SizedBox(height: 22),
        LayoutBuilder(
          builder: (context, constraints) {
            final stacked = constraints.maxWidth < 830;
            final overview = _inventoryOverview();
            final activity = _activityCard();
            return stacked
                ? Column(
                    children: [overview, const SizedBox(height: 16), activity],
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 6, child: overview),
                      const SizedBox(width: 16),
                      Expanded(flex: 4, child: activity),
                    ],
                  );
          },
        ),
        const SizedBox(height: 22),
        LayoutBuilder(
          builder: (context, constraints) {
            final stacked = constraints.maxWidth < 830;
            final tx = _recentTransactions(recent.take(4).toList());
            final alerts = _lowStockPanel();
            return stacked
                ? Column(children: [tx, const SizedBox(height: 16), alerts])
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 6, child: tx),
                      const SizedBox(width: 16),
                      Expanded(flex: 4, child: alerts),
                    ],
                  );
          },
        ),
        const SizedBox(height: 22),
        _recentBooks(newBooks.take(4).toList()),
      ],
    );
  }

  Widget _statCard(
    String label,
    String value,
    String detail,
    IconData icon,
    Color tint,
  ) => Container(
    padding: const EdgeInsets.all(17),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      boxShadow: const [
        BoxShadow(
          color: Color(0x10000000),
          blurRadius: 16,
          offset: Offset(0, 5),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: tint.withValues(alpha: .1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 17, color: tint),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          value,
          style: const TextStyle(
            color: coffee,
            fontSize: 26,
            fontWeight: FontWeight.w700,
            letterSpacing: -1,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          detail,
          style: const TextStyle(color: muted, fontSize: 10),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    ),
  );

  Widget _panel({
    required String title,
    String? subtitle,
    Widget? trailing,
    required Widget child,
  }) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0C000000),
          blurRadius: 14,
          offset: Offset(0, 4),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: coffee,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  ...?subtitle == null
                      ? null
                      : [
                          const SizedBox(height: 4),
                          Text(
                            subtitle,
                            style: const TextStyle(color: muted, fontSize: 11),
                          ),
                        ],
                ],
              ),
            ),
            ?trailing,
          ],
        ),
        const SizedBox(height: 18),
        child,
      ],
    ),
  );

  Widget _inventoryOverview() {
    final portions = [
      ('Available', availableCopies, olive),
      ('Borrowed', borrowedCopies, terracotta),
      (
        'Low stock',
        books
            .where(
              (book) =>
                  book.available > 0 && book.available <= lowStockThreshold,
            )
            .length,
        const Color(0xFFC19A6B),
      ),
      (
        'Out of stock',
        books.where((book) => book.available == 0).length,
        const Color(0xFF9B8273),
      ),
    ];
    return _panel(
      title: 'Book inventory overview',
      subtitle: 'Current availability across your collection',
      trailing: TextButton(
        onPressed: () => setState(() => selected = 1),
        child: const Text('View inventory'),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$totalCopies',
                style: const TextStyle(
                  color: coffee,
                  fontSize: 34,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -1.5,
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(left: 7, bottom: 6),
                child: Text(
                  'total copies',
                  style: TextStyle(color: muted, fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 11,
              child: Row(
                children: portions.map((portion) {
                  final flex = portion.$2 == 0 ? 1 : portion.$2;
                  return Expanded(
                    flex: flex,
                    child: Container(color: portion.$3),
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: 18),
          ...portions.map(
            (portion) => Padding(
              padding: const EdgeInsets.only(bottom: 11),
              child: Row(
                children: [
                  Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: portion.$3,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      portion.$1,
                      style: const TextStyle(color: coffee, fontSize: 12),
                    ),
                  ),
                  Text(
                    '${portion.$2}',
                    style: const TextStyle(
                      color: coffee,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 40,
                    child: Text(
                      totalCopies == 0
                          ? '0%'
                          : '${(portion.$2 / totalCopies * 100).round()}%',
                      textAlign: TextAlign.right,
                      style: const TextStyle(color: muted, fontSize: 10),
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

  Widget _activityCard() {
    final values = List<int>.generate(7, (index) {
      final day = DateTime.now()
          .subtract(Duration(days: 6 - index))
          .toIso8601String()
          .substring(0, 10);
      return loans.where((loan) => loan.borrowedOn == day).length;
    });
    final max = values.fold(1, (a, b) => a > b ? a : b);
    final labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return _panel(
      title: 'Borrowing activity',
      subtitle: 'New checkouts over the last 7 days',
      trailing: const Icon(Icons.more_horiz, color: muted),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${values.fold<int>(0, (sum, n) => sum + n)}',
            style: const TextStyle(
              color: coffee,
              fontSize: 30,
              fontWeight: FontWeight.w700,
            ),
          ),
          const Text(
            'books borrowed this week',
            style: TextStyle(color: muted, fontSize: 11),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 112,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(
                7,
                (index) => Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: FractionallySizedBox(
                              heightFactor: values[index] == 0
                                  ? .08
                                  : values[index] / max,
                              child: Container(
                                constraints: const BoxConstraints(minHeight: 5),
                                decoration: BoxDecoration(
                                  color: index == 6 ? terracotta : beige,
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(5),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 9),
                        Text(
                          labels[index],
                          style: const TextStyle(color: muted, fontSize: 10),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          const Row(
            children: [
              Icon(Icons.circle, size: 8, color: terracotta),
              SizedBox(width: 6),
              Text('Today', style: TextStyle(color: muted, fontSize: 10)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _recentTransactions(List<LibraryTransaction> recent) => _panel(
    title: 'Recent transactions',
    subtitle: 'Latest borrowing activity',
    trailing: TextButton(
      onPressed: () => setState(() => selected = 5),
      child: const Text('See all'),
    ),
    child: recent.isEmpty
        ? _empty(
            'No transactions yet',
            'Borrowing and return activity will appear here.',
          )
        : Column(
            children: recent.map((transaction) {
              final book = _bookById(transaction.bookId);
              return Padding(
                padding: const EdgeInsets.only(bottom: 13),
                child: Row(
                  children: [
                    _bookTile(
                      book?.title ?? 'Book',
                      book?.category ?? 'Library',
                      small: true,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            transaction.borrower,
                            style: const TextStyle(
                              color: coffee,
                              fontWeight: FontWeight.w600,
                              fontSize: 11,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            book?.title ?? 'Removed book',
                            style: const TextStyle(color: muted, fontSize: 10),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    _statusBadge(transaction.type),
                  ],
                ),
              );
            }).toList(),
          ),
  );

  Widget _lowStockPanel() {
    final items = books
        .where((book) => book.available <= lowStockThreshold)
        .toList();
    return _panel(
      title: 'Low stock alerts',
      subtitle: 'Books that may need restocking',
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF2E6),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          '${items.length} alerts',
          style: const TextStyle(
            color: terracotta,
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      child: items.isEmpty
          ? _empty(
              'Stock looks good',
              'No books are below your notification threshold.',
            )
          : Column(
              children: items
                  .take(4)
                  .map(
                    (book) => Padding(
                      padding: const EdgeInsets.only(bottom: 13),
                      child: Row(
                        children: [
                          _bookTile(book.title, book.category, small: true),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              book.title,
                              style: const TextStyle(
                                color: coffee,
                                fontWeight: FontWeight.w600,
                                fontSize: 11,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            '${book.available} left',
                            style: const TextStyle(
                              color: terracotta,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                  .toList(),
            ),
    );
  }

  Widget _recentBooks(List<Book> recent) => _panel(
    title: 'Recently added books',
    subtitle: 'The latest additions to your collection',
    trailing: TextButton(
      onPressed: () => setState(() => selected = 1),
      child: const Text('View all books'),
    ),
    child: recent.isEmpty
        ? _empty(
            'No books added yet',
            'Add your first book to start building your collection.',
          )
        : Wrap(
            spacing: 14,
            runSpacing: 12,
            children: recent
                .map(
                  (book) => SizedBox(
                    width: 220,
                    child: Row(
                      children: [
                        _bookTile(book.title, book.category),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                book.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: coffee,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 11,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                book.author,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: muted,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                )
                .toList(),
          ),
  );

  Widget _inventory(bool mobile) {
    final filtered = books.where((book) {
      final needle = query.trim().toLowerCase();
      final matchesQuery =
          needle.isEmpty ||
          book.title.toLowerCase().contains(needle) ||
          book.author.toLowerCase().contains(needle) ||
          book.isbn.toLowerCase().contains(needle);
      final matchesCategory =
          categoryFilter == 'All categories' || book.category == categoryFilter;
      final matchesAvailability =
          availabilityFilter == 'All status' ||
          (availabilityFilter == 'Available' && book.available > 0) ||
          (availabilityFilter == 'Low stock' &&
              book.available <= lowStockThreshold) ||
          (availabilityFilter == 'Unavailable' && book.available == 0);
      return matchesQuery && matchesCategory && matchesAvailability;
    }).toList();
    if (sortBy == 'Title A–Z') {
      filtered.sort(
        (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
      );
    }
    if (sortBy == 'Stock: lowest first') {
      filtered.sort((a, b) => a.available.compareTo(b.available));
    }
    if (sortBy == 'Recently added') {
      filtered.sort((a, b) => b.added.compareTo(a.added));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _pageHeading(
          'Book inventory',
          'Manage, organize, and keep track of your collection.',
          action: _primaryButton('Add book', Icons.add, () => _showBookForm()),
        ),
        _panel(
          title: 'All books',
          subtitle: '${filtered.length} of ${books.length} titles',
          child: Column(
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  SizedBox(
                    width: mobile ? double.infinity : 260,
                    child: TextField(
                      onChanged: (value) => setState(() => query = value),
                      decoration: const InputDecoration(
                        hintText: 'Search title, author or ISBN',
                        prefixIcon: Icon(Icons.search, size: 19),
                      ),
                    ),
                  ),
                  _dropdown(
                    categoryFilter,
                    ['All categories', ...categories],
                    (value) => setState(() => categoryFilter = value),
                    label: 'Category',
                  ),
                  _dropdown(
                    availabilityFilter,
                    const [
                      'All status',
                      'Available',
                      'Low stock',
                      'Unavailable',
                    ],
                    (value) => setState(() => availabilityFilter = value),
                    label: 'Availability',
                  ),
                  _dropdown(
                    sortBy,
                    const [
                      'Recently added',
                      'Title A–Z',
                      'Stock: lowest first',
                    ],
                    (value) => setState(() => sortBy = value),
                    label: 'Sort',
                  ),
                ],
              ),
              const SizedBox(height: 18),
              if (filtered.isEmpty)
                _empty(
                  'No books found',
                  books.isEmpty
                      ? 'Add a book to get started.'
                      : 'Try changing your search or filters.',
                )
              else
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    headingRowHeight: 42,
                    dataRowMinHeight: 64,
                    dataRowMaxHeight: 72,
                    columnSpacing: 26,
                    headingTextStyle: const TextStyle(
                      color: muted,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                    columns: const [
                      DataColumn(label: Text('BOOK')),
                      DataColumn(label: Text('CATEGORY')),
                      DataColumn(label: Text('ISBN')),
                      DataColumn(label: Text('STOCK')),
                      DataColumn(label: Text('STATUS')),
                      DataColumn(label: Text('ACTIONS')),
                    ],
                    rows: filtered
                        .map(
                          (book) => DataRow(
                            cells: [
                              DataCell(
                                SizedBox(
                                  width: 210,
                                  child: Row(
                                    children: [
                                      _bookTile(
                                        book.title,
                                        book.category,
                                        small: true,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              book.title,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color: coffee,
                                                fontWeight: FontWeight.w600,
                                                fontSize: 11,
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              book.author,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color: muted,
                                                fontSize: 10,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              DataCell(
                                Text(
                                  book.category,
                                  style: const TextStyle(
                                    color: coffee,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                              DataCell(
                                Text(
                                  book.isbn,
                                  style: const TextStyle(
                                    color: muted,
                                    fontSize: 10,
                                  ),
                                ),
                              ),
                              DataCell(
                                Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${book.available} available',
                                      style: const TextStyle(
                                        color: coffee,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      '${book.borrowed} borrowed · ${book.quantity} total',
                                      style: const TextStyle(
                                        color: muted,
                                        fontSize: 9,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              DataCell(_statusBadge(book.status)),
                              DataCell(
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _iconAction(
                                      Icons.visibility_outlined,
                                      'View details',
                                      () => _showBookDetails(book),
                                    ),
                                    _iconAction(
                                      Icons.edit_outlined,
                                      'Edit book',
                                      () => _showBookForm(book: book),
                                    ),
                                    _iconAction(
                                      Icons.delete_outline,
                                      'Delete book',
                                      () => _deleteBook(book),
                                    ),
                                  ],
                                ),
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
      ],
    );
  }

  Widget _categoriesPage(bool mobile) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _pageHeading(
          'Categories',
          'Keep your books organized into collections.',
          action: _primaryButton(
            'Add category',
            Icons.add,
            () => _showCategoryForm(),
          ),
        ),
        _panel(
          title: 'Your collections',
          subtitle: '${categories.length} categories',
          child: categories.isEmpty
              ? _empty(
                  'No categories yet',
                  'Create a category to organize your books.',
                )
              : Wrap(
                  spacing: 14,
                  runSpacing: 14,
                  children: categories.map((category) {
                    final count = books
                        .where((book) => book.category == category)
                        .length;
                    return Container(
                      width: mobile ? double.infinity : 250,
                      padding: const EdgeInsets.all(17),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFCF7),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFF0E7DC)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: beige.withValues(alpha: .55),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.auto_stories_outlined,
                              color: terracotta,
                              size: 19,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  category,
                                  style: const TextStyle(
                                    color: coffee,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '$count ${count == 1 ? 'book' : 'books'}',
                                  style: const TextStyle(
                                    color: muted,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          _iconAction(
                            Icons.edit_outlined,
                            'Edit category',
                            () => _showCategoryForm(category: category),
                          ),
                          _iconAction(
                            Icons.delete_outline,
                            'Delete category',
                            () => _deleteCategory(category),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
        ),
      ],
    );
  }

  Widget _loansPage(bool mobile, {required bool returned}) {
    final visible =
        loans.where((loan) => returned ? loan.returned : !loan.returned).where((
          loan,
        ) {
          final needle = borrowerQuery.trim().toLowerCase();
          final book = _bookFor(loan);
          return needle.isEmpty ||
              loan.borrower.toLowerCase().contains(needle) ||
              (book?.title.toLowerCase().contains(needle) ?? false);
        }).toList()..sort((a, b) => b.borrowedOn.compareTo(a.borrowedOn));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _pageHeading(
          returned ? 'Returned books' : 'Borrowed books',
          returned
              ? 'A record of books returned to your library.'
              : 'Track active checkouts and manage returns.',
          action: returned
              ? null
              : _primaryButton('New checkout', Icons.add, _showBorrowForm),
        ),
        _panel(
          title: returned ? 'Return history' : 'Active checkouts',
          subtitle:
              '${visible.length} ${returned ? 'returned books' : 'active loans'}${!returned && overdueCount > 0 ? ' · $overdueCount overdue' : ''}',
          child: Column(
            children: [
              SizedBox(
                width: mobile ? double.infinity : 340,
                child: TextField(
                  onChanged: (value) => setState(() => borrowerQuery = value),
                  decoration: const InputDecoration(
                    hintText: 'Search borrower or book',
                    prefixIcon: Icon(Icons.search, size: 19),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (visible.isEmpty)
                _empty(
                  returned ? 'No returns yet' : 'No active checkouts',
                  returned
                      ? 'Completed returns will appear here.'
                      : 'Check out a book to see active loans here.',
                )
              else
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    headingRowHeight: 42,
                    dataRowMinHeight: 62,
                    dataRowMaxHeight: 70,
                    columnSpacing: 28,
                    headingTextStyle: const TextStyle(
                      color: muted,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                    columns: [
                      const DataColumn(label: Text('BORROWER')),
                      const DataColumn(label: Text('BOOK')),
                      const DataColumn(label: Text('BORROWED')),
                      DataColumn(
                        label: Text(returned ? 'RETURNED' : 'DUE DATE'),
                      ),
                      const DataColumn(label: Text('STATUS')),
                      if (!returned) const DataColumn(label: Text('ACTION')),
                    ],
                    rows: visible.map((loan) {
                      final book = _bookFor(loan);
                      return DataRow(
                        cells: [
                          DataCell(
                            SizedBox(
                              width: 145,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    loan.borrower,
                                    style: const TextStyle(
                                      color: coffee,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 11,
                                    ),
                                  ),
                                  Text(
                                    loan.phone,
                                    style: const TextStyle(
                                      color: muted,
                                      fontSize: 10,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          DataCell(
                            Text(
                              book?.title ?? 'Removed book',
                              style: const TextStyle(
                                color: coffee,
                                fontSize: 11,
                              ),
                            ),
                          ),
                          DataCell(
                            Text(
                              _displayDate(loan.borrowedOn),
                              style: const TextStyle(
                                color: muted,
                                fontSize: 11,
                              ),
                            ),
                          ),
                          DataCell(
                            Text(
                              _displayDate(
                                returned ? loan.returnedOn! : loan.dueOn,
                              ),
                              style: const TextStyle(
                                color: coffee,
                                fontSize: 11,
                              ),
                            ),
                          ),
                          DataCell(
                            _statusBadge(
                              returned
                                  ? 'Returned'
                                  : loan.overdue
                                  ? 'Overdue'
                                  : 'Borrowed',
                            ),
                          ),
                          if (!returned)
                            DataCell(
                              TextButton.icon(
                                onPressed: book == null
                                    ? null
                                    : () => _processReturn(loan),
                                icon: const Icon(
                                  Icons.assignment_return_outlined,
                                  size: 15,
                                ),
                                label: const Text('Return'),
                              ),
                            ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _transactionsPage(bool mobile) {
    final visible = transactions.where((transaction) {
      final needle = query.trim().toLowerCase();
      final book = _bookById(transaction.bookId);
      final matchText =
          needle.isEmpty ||
          transaction.borrower.toLowerCase().contains(needle) ||
          (book?.title.toLowerCase().contains(needle) ?? false);
      final matchesType =
          transactionFilter == 'All types' ||
          transaction.type == transactionFilter;
      return matchText && matchesType;
    }).toList();
    visible.sort(
      (a, b) => transactionSort == 'Newest first'
          ? b.date.compareTo(a.date)
          : a.date.compareTo(b.date),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _pageHeading(
          'Transactions',
          'A complete record of borrowing and returns.',
        ),
        _panel(
          title: 'Transaction history',
          subtitle: '${visible.length} records',
          child: Column(
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  SizedBox(
                    width: mobile ? double.infinity : 280,
                    child: TextField(
                      onChanged: (value) => setState(() => query = value),
                      decoration: const InputDecoration(
                        hintText: 'Search borrower or book',
                        prefixIcon: Icon(Icons.search, size: 19),
                      ),
                    ),
                  ),
                  _dropdown(
                    transactionFilter,
                    const ['All types', 'Borrow', 'Return'],
                    (value) => setState(() => transactionFilter = value),
                    label: 'Transaction type',
                  ),
                  _dropdown(
                    transactionSort,
                    const ['Newest first', 'Oldest first'],
                    (value) => setState(() => transactionSort = value),
                    label: 'Sort by date',
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (visible.isEmpty)
                _empty(
                  'No transactions found',
                  'Borrowing and return records will show up here.',
                )
              else
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    headingRowHeight: 42,
                    dataRowMinHeight: 58,
                    dataRowMaxHeight: 68,
                    columnSpacing: 30,
                    headingTextStyle: const TextStyle(
                      color: muted,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                    columns: const [
                      DataColumn(label: Text('TRANSACTION ID')),
                      DataColumn(label: Text('BOOK / BORROWER')),
                      DataColumn(label: Text('TYPE')),
                      DataColumn(label: Text('DATE')),
                      DataColumn(label: Text('STATUS')),
                    ],
                    rows: visible.map((transaction) {
                      return DataRow(
                        cells: [
                          DataCell(
                            Text(
                              transaction.id,
                              style: const TextStyle(
                                color: muted,
                                fontSize: 11,
                              ),
                            ),
                          ),
                          DataCell(
                            SizedBox(
                              width: 210,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _bookById(transaction.bookId)?.title ??
                                        'Removed book',
                                    style: const TextStyle(
                                      color: coffee,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 11,
                                    ),
                                  ),
                                  Text(
                                    transaction.borrower,
                                    style: const TextStyle(
                                      color: muted,
                                      fontSize: 10,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          DataCell(_statusBadge(transaction.type)),
                          DataCell(
                            Text(
                              _displayDate(transaction.date),
                              style: const TextStyle(
                                color: muted,
                                fontSize: 11,
                              ),
                            ),
                          ),
                          DataCell(_statusBadge(transaction.status)),
                        ],
                      );
                    }).toList(),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _reportsPage(bool mobile) {
    final mostBorrowed = books.toList()
      ..sort((a, b) => b.borrowed.compareTo(a.borrowed));
    final now = DateTime.now();
    final periodStart = reportPeriod == 'Last 30 days'
        ? now.subtract(const Duration(days: 30))
        : reportPeriod == 'This year'
        ? DateTime(now.year)
        : DateTime(2000);
    final periodTransactions = transactions.where((transaction) {
      final date = DateTime.tryParse(transaction.date);
      return date != null && !date.isBefore(periodStart);
    });
    final stats = [
      ('Total inventory', '$totalCopies', Icons.library_books_outlined),
      ('Available copies', '$availableCopies', Icons.check_circle_outline),
      (
        'Checkouts in period',
        '${periodTransactions.where((transaction) => transaction.type == 'Borrow').length}',
        Icons.bookmark_border,
      ),
      (
        'Returns in period',
        '${periodTransactions.where((transaction) => transaction.type == 'Return').length}',
        Icons.assignment_return_outlined,
      ),
    ];
    final csv = StringBuffer(
      'Book ID,Title,Author,Category,ISBN,Total,Available,Borrowed,Status\n',
    );
    for (final book in books) {
      csv.writeln(
        '"${book.id}","${book.title}","${book.author}","${book.category}","${book.isbn}",${book.quantity},${book.available},${book.borrowed},"${book.status}"',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _pageHeading(
          'Reports & analytics',
          'A clear view of your collection and circulation.',
          action: _primaryButton(
            'Export CSV',
            Icons.download_outlined,
            () async {
              await Clipboard.setData(ClipboardData(text: csv.toString()));
              _notify(
                'Inventory report copied as CSV. Paste it into a spreadsheet to save.',
              );
            },
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: _dropdown(
              reportPeriod,
              const ['All time', 'Last 30 days', 'This year'],
              (value) => setState(() => reportPeriod = value),
              label: 'Report period',
            ),
          ),
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final count = constraints.maxWidth > 800 ? 4 : 2;
            return Wrap(
              spacing: 14,
              runSpacing: 14,
              children: stats
                  .map(
                    (stat) => SizedBox(
                      width: (constraints.maxWidth - (count - 1) * 14) / count,
                      child: _statCard(
                        stat.$1,
                        stat.$2,
                        'Updated just now',
                        stat.$3,
                        terracotta,
                      ),
                    ),
                  )
                  .toList(),
            );
          },
        ),
        const SizedBox(height: 20),
        LayoutBuilder(
          builder: (context, constraints) {
            final dist = _categoryDistribution();
            final chart = _panel(
              title: 'Category distribution',
              subtitle: 'Titles across your collections',
              child: dist.isEmpty
                  ? _empty(
                      'No category data',
                      'Add books to see category distribution.',
                    )
                  : Column(
                      children: dist.map((entry) {
                        final total = books.isEmpty ? 1 : books.length;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 13),
                          child: Row(
                            children: [
                              Expanded(
                                flex: 2,
                                child: Text(
                                  entry.$1,
                                  style: const TextStyle(
                                    color: coffee,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 5,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: LinearProgressIndicator(
                                    value: entry.$2 / total,
                                    minHeight: 9,
                                    backgroundColor: beige.withValues(
                                      alpha: .5,
                                    ),
                                    color: terracotta,
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: 40,
                                child: Text(
                                  '${entry.$2}',
                                  textAlign: TextAlign.right,
                                  style: const TextStyle(
                                    color: muted,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
            );
            final top = _panel(
              title: 'Most borrowed books',
              subtitle: 'Titles with the most active loans',
              child: mostBorrowed.isEmpty
                  ? _empty(
                      'No books yet',
                      'Book circulation data will show here.',
                    )
                  : Column(
                      children: mostBorrowed
                          .take(5)
                          .map(
                            (book) => Padding(
                              padding: const EdgeInsets.only(bottom: 13),
                              child: Row(
                                children: [
                                  _bookTile(
                                    book.title,
                                    book.category,
                                    small: true,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      book.title,
                                      style: const TextStyle(
                                        color: coffee,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Text(
                                    '${book.borrowed} on loan',
                                    style: const TextStyle(
                                      color: muted,
                                      fontSize: 10,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                          .toList(),
                    ),
            );
            return constraints.maxWidth < 800
                ? Column(children: [chart, const SizedBox(height: 16), top])
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: chart),
                      const SizedBox(width: 16),
                      Expanded(child: top),
                    ],
                  );
          },
        ),
        const SizedBox(height: 18),
        _panel(
          title: 'Overdue books',
          subtitle: '$overdueCount books need follow-up',
          child: overdueCount == 0
              ? _empty('No overdue books', 'All borrowed books are on track.')
              : Column(
                  children: loans
                      .where((loan) => loan.overdue)
                      .map(
                        (loan) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const CircleAvatar(
                            backgroundColor: Color(0xFFFFF2E6),
                            child: Icon(
                              Icons.schedule,
                              color: terracotta,
                              size: 18,
                            ),
                          ),
                          title: Text(
                            _bookFor(loan)?.title ?? 'Removed book',
                            style: const TextStyle(
                              color: coffee,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            '${loan.borrower} · Due ${_displayDate(loan.dueOn)}',
                            style: const TextStyle(color: muted, fontSize: 10),
                          ),
                          trailing: _statusBadge('Overdue'),
                        ),
                      )
                      .toList(),
                ),
        ),
      ],
    );
  }

  List<(String, int)> _categoryDistribution() =>
      categories
          .map(
            (category) => (
              category,
              books.where((book) => book.category == category).length,
            ),
          )
          .where((entry) => entry.$2 > 0)
          .toList()
        ..sort((a, b) => b.$2.compareTo(a.$2));

  Widget _settingsPage(bool mobile) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _pageHeading(
        'Settings',
        'Manage your library preferences and account details.',
      ),
      _panel(
        title: 'Application information',
        subtitle: 'Customize your workspace',
        child: Column(
          children: [
            _readOnlySetting('Application name', 'BookTrack'),
            const Divider(height: 24, color: Color(0xFFF0E7DC)),
            _readOnlySetting('Workspace', 'Library inventory management'),
            const Divider(height: 24, color: Color(0xFFF0E7DC)),
            _readOnlySetting('Signed in as', adminName),
          ],
        ),
      ),
      const SizedBox(height: 16),
      _panel(
        title: 'Inventory notifications',
        subtitle: 'Choose when a book should be flagged as low stock',
        child: Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Low-stock threshold',
                    style: TextStyle(
                      color: coffee,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Alert when available copies reach this number or fewer.',
                    style: TextStyle(color: muted, fontSize: 11),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: lowStockThreshold > 0
                  ? () async {
                      setState(() => lowStockThreshold--);
                      await _save();
                    }
                  : null,
              icon: const Icon(Icons.remove_circle_outline),
              color: terracotta,
              tooltip: 'Decrease threshold',
            ),
            Text(
              '$lowStockThreshold',
              style: const TextStyle(
                color: coffee,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            IconButton(
              onPressed: () async {
                setState(() => lowStockThreshold++);
                await _save();
              },
              icon: const Icon(Icons.add_circle_outline),
              color: terracotta,
              tooltip: 'Increase threshold',
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      _panel(
        title: 'Your profile',
        subtitle: 'Administrator account',
        child: Row(
          children: [
            const CircleAvatar(
              radius: 24,
              backgroundColor: beige,
              child: Icon(Icons.person_outline, color: coffee),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    adminName,
                    style: TextStyle(
                      color: coffee,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                  Text(
                    adminEmail,
                    style: TextStyle(color: muted, fontSize: 11),
                  ),
                ],
              ),
            ),
            OutlinedButton.icon(
              onPressed: _showProfileForm,
              icon: const Icon(Icons.edit_outlined, size: 15),
              label: const Text('Edit profile'),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _readOnlySetting(String label, String value) => Row(
    children: [
      Expanded(
        child: Text(label, style: const TextStyle(color: muted, fontSize: 12)),
      ),
      Text(
        value,
        style: const TextStyle(
          color: coffee,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    ],
  );

  Widget _primaryButton(String label, IconData icon, VoidCallback onPressed) =>
      FilledButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 17),
        label: Text(label),
        style: FilledButton.styleFrom(
          backgroundColor: terracotta,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
          ),
        ),
      );

  Widget _dropdown(
    String value,
    List<String> options,
    ValueChanged<String> onChanged, {
    required String label,
  }) => SizedBox(
    width: 160,
    child: DropdownButtonFormField<String>(
      initialValue: options.contains(value) ? value : options.first,
      decoration: InputDecoration(
        labelText: label,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      ),
      isExpanded: true,
      items: options
          .map(
            (option) => DropdownMenuItem(
              value: option,
              child: Text(
                option,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12),
              ),
            ),
          )
          .toList(),
      onChanged: (next) {
        if (next != null) onChanged(next);
      },
    ),
  );

  Widget _statusBadge(String status) {
    final isGood =
        status == 'Available' || status == 'Returned' || status == 'Completed';
    final isAlert =
        status == 'Overdue' || status == 'Low stock' || status == 'Unavailable';
    final color = isGood
        ? olive
        : isAlert
        ? terracotta
        : const Color(0xFF8A705A);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _bookTile(String title, String category, {bool small = false}) {
    final colors = [
      coffee,
      olive,
      terracotta,
      const Color(0xFF88745D),
      const Color(0xFF9B8273),
    ];
    final color =
        colors[(title.codeUnits.fold<int>(0, (sum, char) => sum + char)) %
            colors.length];
    return Container(
      width: small ? 34 : 43,
      height: small ? 42 : 54,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Center(
        child: Text(
          title.isEmpty ? '?' : title.substring(0, 1).toUpperCase(),
          style: TextStyle(
            color: Colors.white.withValues(alpha: .9),
            fontWeight: FontWeight.w700,
            fontSize: small ? 15 : 18,
          ),
        ),
      ),
    );
  }

  Widget _iconAction(IconData icon, String tooltip, VoidCallback action) =>
      IconButton(
        visualDensity: VisualDensity.compact,
        tooltip: tooltip,
        onPressed: action,
        icon: Icon(icon, size: 17, color: muted),
      );

  Widget _empty(String title, String description) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 22),
    child: Center(
      child: Column(
        children: [
          const Icon(
            Icons.auto_stories_outlined,
            size: 28,
            color: Color(0xFFC5B6A8),
          ),
          const SizedBox(height: 9),
          Text(
            title,
            style: const TextStyle(
              color: coffee,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            description,
            textAlign: TextAlign.center,
            style: const TextStyle(color: muted, fontSize: 10),
          ),
        ],
      ),
    ),
  );

  String _displayDate(String iso) {
    final date = DateTime.tryParse(iso);
    if (date == null) return iso;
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
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  Future<void> _showBookDetails(Book book) async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          book.title,
          style: const TextStyle(color: coffee, fontWeight: FontWeight.w700),
        ),
        content: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('by ${book.author}', style: const TextStyle(color: muted)),
              const SizedBox(height: 18),
              _detailLine('Book ID', book.id),
              _detailLine('ISBN', book.isbn),
              _detailLine('Category', book.category),
              _detailLine('Publisher', book.publisher),
              _detailLine('Publication year', '${book.year}'),
              _detailLine('Added on', _displayDate(book.added)),
              _detailLine(
                'Copies',
                '${book.available} available · ${book.borrowed} borrowed · ${book.quantity} total',
              ),
              _detailLine('Status', book.status),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _detailLine(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      children: [
        SizedBox(
          width: 115,
          child: Text(
            label,
            style: const TextStyle(color: muted, fontSize: 12),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: coffee,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    ),
  );

  Future<void> _showBookForm({Book? book}) async {
    final formKey = GlobalKey<FormState>();
    final title = TextEditingController(text: book?.title ?? '');
    final author = TextEditingController(text: book?.author ?? '');
    final isbn = TextEditingController(text: book?.isbn ?? '');
    final publisher = TextEditingController(text: book?.publisher ?? '');
    final year = TextEditingController(
      text: book?.year.toString() ?? DateTime.now().year.toString(),
    );
    final quantity = TextEditingController(
      text: book?.quantity.toString() ?? '1',
    );
    var category =
        book?.category ?? (categories.isNotEmpty ? categories.first : '');
    final categoryController = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            book == null ? 'Add a book' : 'Edit book',
            style: const TextStyle(color: coffee, fontWeight: FontWeight.w700),
          ),
          content: SizedBox(
            width: 480,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _formField(title, 'Book title', required: true),
                    const SizedBox(height: 11),
                    _formField(author, 'Author', required: true),
                    const SizedBox(height: 11),
                    _formField(isbn, 'ISBN', required: true),
                    const SizedBox(height: 11),
                    Row(
                      children: [
                        Expanded(
                          child: categories.isEmpty
                              ? _formField(
                                  categoryController,
                                  'Category',
                                  required: true,
                                )
                              : DropdownButtonFormField<String>(
                                  initialValue: categories.contains(category)
                                      ? category
                                      : categories.first,
                                  decoration: const InputDecoration(
                                    labelText: 'Category',
                                  ),
                                  items: categories
                                      .map(
                                        (item) => DropdownMenuItem(
                                          value: item,
                                          child: Text(item),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (value) => setDialogState(
                                    () => category = value ?? category,
                                  ),
                                ),
                        ),
                        if (categories.isNotEmpty)
                          IconButton(
                            tooltip: 'Create a new category',
                            onPressed: () async {
                              final controller = TextEditingController();
                              final value = await _promptText(
                                'New category',
                                'Category name',
                                controller,
                              );
                              if (value != null && value.trim().isNotEmpty) {
                                if (!categories.contains(value.trim())) {
                                  setState(() => categories.add(value.trim()));
                                  await _save();
                                }
                                setDialogState(() => category = value.trim());
                              }
                            },
                            icon: const Icon(
                              Icons.add_circle_outline,
                              color: terracotta,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 11),
                    _formField(publisher, 'Publisher'),
                    const SizedBox(height: 11),
                    Row(
                      children: [
                        Expanded(
                          child: _formField(
                            year,
                            'Publication year',
                            required: true,
                            numeric: true,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _formField(
                            quantity,
                            'Total quantity',
                            required: true,
                            numeric: true,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(dialogContext, true);
                }
              },
              style: FilledButton.styleFrom(backgroundColor: terracotta),
              child: Text(book == null ? 'Add book' : 'Save changes'),
            ),
          ],
        ),
      ),
    );
    if (result == true) {
      final parsedYear = int.tryParse(year.text.trim())!;
      final parsedQuantity = int.tryParse(quantity.text.trim())!;
      final finalCategory = category.isNotEmpty
          ? category
          : categoryController.text.trim();
      if (finalCategory.isNotEmpty && !categories.contains(finalCategory)) {
        categories.add(finalCategory);
      }
      if (book == null) {
        final id = 'BK-${DateTime.now().microsecondsSinceEpoch}';
        books.insert(
          0,
          Book(
            id: id,
            title: title.text.trim(),
            author: author.text.trim(),
            category: finalCategory,
            isbn: isbn.text.trim(),
            publisher: publisher.text.trim().isEmpty
                ? '—'
                : publisher.text.trim(),
            year: parsedYear,
            quantity: parsedQuantity,
            added: DateTime.now().toIso8601String().substring(0, 10),
          ),
        );
      } else {
        if (parsedQuantity < book.borrowed) {
          _notify(
            'Quantity cannot be less than the ${book.borrowed} copies currently on loan.',
            isError: true,
          );
          return;
        }
        book
          ..title = title.text.trim()
          ..author = author.text.trim()
          ..category = finalCategory
          ..isbn = isbn.text.trim()
          ..publisher = publisher.text.trim().isEmpty
              ? '—'
              : publisher.text.trim()
          ..year = parsedYear
          ..quantity = parsedQuantity;
      }
      await _save();
      if (mounted) setState(() {});
      _notify(
        book == null
            ? 'Book added to your inventory.'
            : 'Book details updated.',
      );
    }
  }

  Widget _formField(
    TextEditingController controller,
    String label, {
    bool required = false,
    bool numeric = false,
  }) => TextFormField(
    controller: controller,
    keyboardType: numeric ? TextInputType.number : TextInputType.text,
    decoration: InputDecoration(labelText: label),
    validator: (value) {
      final text = value?.trim() ?? '';
      if (required && text.isEmpty) return '$label is required';
      if (numeric && text.isNotEmpty && int.tryParse(text) == null) {
        return 'Enter a whole number';
      }
      if (numeric &&
          text.isNotEmpty &&
          int.tryParse(text)! < (label == 'Publication year' ? 1000 : 0)) {
        return label == 'Publication year'
            ? 'Enter a valid year'
            : 'Quantity cannot be negative';
      }
      return null;
    },
  );

  Future<String?> _promptText(
    String title,
    String label,
    TextEditingController controller,
  ) async => showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title, style: const TextStyle(color: coffee)),
      content: TextField(
        controller: controller,
        autofocus: true,
        decoration: InputDecoration(labelText: label),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (controller.text.trim().isNotEmpty) {
              Navigator.pop(context, controller.text.trim());
            }
          },
          style: FilledButton.styleFrom(backgroundColor: terracotta),
          child: const Text('Save'),
        ),
      ],
    ),
  );

  Future<void> _deleteBook(Book book) async {
    if (book.borrowed > 0) {
      _notify(
        'Return all borrowed copies before deleting this book.',
        isError: true,
      );
      return;
    }
    final confirm = await _confirm(
      'Delete book?',
      '“${book.title}” will be permanently removed from your inventory.',
    );
    if (!confirm) return;
    books.remove(book);
    await _save();
    if (mounted) setState(() {});
    _notify('Book deleted.');
  }

  Future<bool> _confirm(String title, String message) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title, style: const TextStyle(color: coffee)),
          content: Text(message, style: const TextStyle(color: muted)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              style: FilledButton.styleFrom(backgroundColor: terracotta),
              child: const Text('Delete'),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _showCategoryForm({String? category}) async {
    final controller = TextEditingController(text: category ?? '');
    final value = await _promptText(
      category == null ? 'Add category' : 'Edit category',
      'Category name',
      controller,
    );
    if (value == null) return;
    final normalized = value.trim();
    if (categories.any(
      (item) =>
          item.toLowerCase() == normalized.toLowerCase() && item != category,
    )) {
      _notify('That category already exists.', isError: true);
      return;
    }
    if (category == null) {
      categories.add(normalized);
    } else {
      final index = categories.indexOf(category);
      if (index >= 0) categories[index] = normalized;
      for (final book in books.where((book) => book.category == category)) {
        book.category = normalized;
      }
    }
    await _save();
    if (mounted) setState(() {});
    _notify(category == null ? 'Category added.' : 'Category updated.');
  }

  Future<void> _deleteCategory(String category) async {
    final count = books.where((book) => book.category == category).length;
    final confirm = await _confirm(
      'Delete category?',
      count > 0
          ? '$count book${count == 1 ? '' : 's'} use this category. Move them to Reference Books first.'
          : '“$category” will be removed.',
    );
    if (!confirm) return;
    if (count > 0) {
      _notify(
        'Move the books to another category before deleting this one.',
        isError: true,
      );
      return;
    }
    categories.remove(category);
    await _save();
    if (mounted) setState(() {});
    _notify('Category deleted.');
  }

  Future<void> _showProfileForm() async {
    final formKey = GlobalKey<FormState>();
    final name = TextEditingController(text: adminName);
    final email = TextEditingController(text: adminEmail);
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(
          'Edit profile',
          style: TextStyle(color: coffee, fontWeight: FontWeight.w700),
        ),
        content: SizedBox(
          width: 380,
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: name,
                  decoration: const InputDecoration(labelText: 'Full name'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Name is required'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Email address'),
                  validator: (value) =>
                      value != null &&
                          RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                              .hasMatch(value.trim())
                      ? null
                      : 'Enter a valid email address',
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(context, true);
              }
            },
            style: FilledButton.styleFrom(backgroundColor: terracotta),
            child: const Text('Save profile'),
          ),
        ],
      ),
    );
    if (saved == true) {
      setState(() {
        adminName = name.text.trim();
        adminEmail = email.text.trim();
      });
      await _save();
      _notify('Profile updated.');
    }
  }

  Future<void> _showBorrowForm() async {
    final available = books.where((book) => book.available > 0).toList();
    if (available.isEmpty) {
      _notify('There are no available copies to borrow.', isError: true);
      return;
    }
    final formKey = GlobalKey<FormState>();
    final borrower = TextEditingController();
    final phone = TextEditingController();
    var bookId = available.first.id;
    var dueDate = DateTime.now().add(const Duration(days: 14));
    final success = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text(
            'New checkout',
            style: TextStyle(color: coffee, fontWeight: FontWeight.w700),
          ),
          content: SizedBox(
            width: 440,
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _formField(borrower, 'Borrower full name', required: true),
                  const SizedBox(height: 12),
                  _formField(phone, 'Contact number', required: true),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: bookId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Book to borrow',
                    ),
                    items: available
                        .map(
                          (book) => DropdownMenuItem(
                            value: book.id,
                            child: SizedBox(
                              width: 350,
                              child: Text(
                                '${book.title} (${book.available} available)',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (value) =>
                        setDialogState(() => bookId = value ?? bookId),
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Expected return date',
                      style: TextStyle(color: coffee, fontSize: 12),
                    ),
                    subtitle: Text(
                      _displayDate(dueDate.toIso8601String().substring(0, 10)),
                      style: const TextStyle(color: muted, fontSize: 11),
                    ),
                    trailing: const Icon(
                      Icons.calendar_month_outlined,
                      color: terracotta,
                    ),
                    onTap: () async {
                      final date = await showDatePicker(
                        context: context,
                        initialDate: dueDate,
                        firstDate: DateTime.now().add(const Duration(days: 1)),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                      );
                      if (date != null) setDialogState(() => dueDate = date);
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(context, true);
                }
              },
              style: FilledButton.styleFrom(backgroundColor: terracotta),
              child: const Text('Confirm checkout'),
            ),
          ],
        ),
      ),
    );
    if (success == true) {
      final book = books.firstWhere((item) => item.id == bookId);
      if (book.available <= 0) {
        _notify('This book is no longer available.', isError: true);
        return;
      }
      book.borrowed++;
      final transactionId = 'TR-${DateTime.now().microsecondsSinceEpoch}';
      loans.insert(
        0,
        Loan(
          id: transactionId,
          bookId: book.id,
          borrower: borrower.text.trim(),
          phone: phone.text.trim(),
          borrowedOn: DateTime.now().toIso8601String().substring(0, 10),
          dueOn: dueDate.toIso8601String().substring(0, 10),
        ),
      );
      transactions.insert(
        0,
        LibraryTransaction(
          id: transactionId,
          bookId: book.id,
          borrower: borrower.text.trim(),
          type: 'Borrow',
          date: DateTime.now().toIso8601String().substring(0, 10),
          status: 'Active',
        ),
      );
      await _save();
      if (mounted) setState(() {});
      _notify('Checkout recorded. ${book.available} copies remain available.');
    }
  }

  Future<void> _processReturn(Loan loan) async {
    final confirm =
        await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text(
              'Process book return?',
              style: TextStyle(color: coffee),
            ),
            content: Text(
              'Record the return of “${_bookFor(loan)?.title ?? 'this book'}” from ${loan.borrower}?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                style: FilledButton.styleFrom(backgroundColor: terracotta),
                child: const Text('Confirm return'),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirm) return;
    final book = _bookFor(loan);
    if (book == null || book.borrowed <= 0) {
      _notify(
        'This loan no longer matches an inventory record.',
        isError: true,
      );
      return;
    }
    book.borrowed--;
    loan.returnedOn = DateTime.now().toIso8601String().substring(0, 10);
    transactions.insert(
      0,
      LibraryTransaction(
        id: 'RT-${DateTime.now().microsecondsSinceEpoch}',
        bookId: book.id,
        borrower: loan.borrower,
        type: 'Return',
        date: loan.returnedOn!,
        status: 'Completed',
      ),
    );
    await _save();
    if (mounted) setState(() {});
    _notify('Return recorded. ${book.available} copies are now available.');
  }
}
