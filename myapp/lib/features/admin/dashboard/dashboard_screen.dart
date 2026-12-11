import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/custom_appbar.dart';
import '../../../shared/widgets/custom_sidebar.dart';
import '../profile/admin_profile_screen.dart';
import 'best_selling_books.dart';
import 'dashboard_card.dart';
import 'low_stock_books.dart';
import 'recent_transactions.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  String _selectedPage = 'Dashboard';
  String _searchQuery = '';
  String _adminName = 'Alex Morgan';
  String _adminEmail = 'alex.morgan@bookstore.com';
  String _adminUsername = 'alexmorgan';
  bool _isSignedIn = true;

  void _navigate(String page) {
    if (MediaQuery.sizeOf(context).width < 1000 &&
        Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }

    setState(() => _selectedPage = page);
  }

  Future<void> _confirmLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log out of Bookstore?'),
        content: const Text(
          'You will leave this admin dashboard on this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );

    if (!mounted || shouldLogout != true) return;

    if (MediaQuery.sizeOf(context).width < 1000 &&
        Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }

    setState(() => _isSignedIn = false);
  }

  void _saveProfile(AdminProfileData profile) {
    setState(() {
      _adminName = profile.fullName;
      _adminEmail = profile.email;
      _adminUsername = profile.username;
    });

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Profile changes saved for this session.'),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final isWideLayout = MediaQuery.sizeOf(context).width >= 1000;

    if (!_isSignedIn) {
      return _SignedOutScreen(
        onReturn: () => setState(() {
          _isSignedIn = true;
          _selectedPage = 'Dashboard';
        }),
      );
    }

    final sidebar = CustomSidebar(
      selectedPage: _selectedPage,
      onNavigate: _navigate,
      onLogout: _confirmLogout,
    );

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.cream,
      drawer: isWideLayout
          ? null
          : Drawer(
              width: 256,
              child: CustomSidebar(
                selectedPage: _selectedPage,
                onNavigate: _navigate,
                onLogout: _confirmLogout,
              ),
            ),
      body: isWideLayout
          ? Row(
              children: [
                sidebar,
                Expanded(child: _buildMainContent()),
              ],
            )
          : _buildMainContent(showMenuButton: true),
    );
  }

  Widget _buildMainContent({bool showMenuButton = false}) {
    return Column(
      children: [
        CustomAppBar(
          title: _selectedPage,
          adminName: _adminName,
          onSearchChanged: (value) => setState(() => _searchQuery = value),
          onProfileTap: () => _navigate('Profile'),
          onLogout: _confirmLogout,
          onNotificationsTap: () {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                const SnackBar(
                  content: Text('You are all caught up on notifications.'),
                ),
              );
          },
          onMenuTap: showMenuButton
              ? () => _scaffoldKey.currentState?.openDrawer()
              : null,
        ),
        Expanded(child: _buildPage()),
      ],
    );
  }

  Widget _buildPage() {
    if (_selectedPage == 'Dashboard') {
      return _DashboardContent(
        searchQuery: _searchQuery,
        onNavigate: _navigate,
      );
    }

    if (_selectedPage == 'Profile') {
      return AdminProfileScreen(
        fullName: _adminName,
        email: _adminEmail,
        username: _adminUsername,
        onSave: _saveProfile,
      );
    }

    return _ModuleOverview(page: _selectedPage);
  }
}

class _DashboardContent extends StatelessWidget {
  const _DashboardContent({
    required this.searchQuery,
    required this.onNavigate,
  });

  final String searchQuery;
  final ValueChanged<String> onNavigate;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final horizontalPadding = constraints.maxWidth < 600 ? 16.0 : 28.0;

        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            27,
            horizontalPadding,
            32,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Welcome back, Admin!',
                style: TextStyle(
                  color: AppColors.darkCoffee,
                  fontSize: 25,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 7),
              const Text(
                "Here's what's happening in your bookstore today.",
                style: TextStyle(color: AppColors.oliveGreen, fontSize: 13),
              ),
              const SizedBox(height: 23),
              LayoutBuilder(
                builder: (context, cardConstraints) {
                  final columns = cardConstraints.maxWidth >= 1120
                      ? 4
                      : cardConstraints.maxWidth >= 620
                      ? 2
                      : 1;
                  const spacing = 15.0;
                  final cardWidth =
                      (cardConstraints.maxWidth - spacing * (columns - 1)) /
                      columns;

                  return Wrap(
                    spacing: spacing,
                    runSpacing: spacing,
                    children: [
                      SizedBox(
                        width: cardWidth,
                        child: const DashboardCard(
                          title: 'Total Books',
                          value: '1,284',
                          icon: Icons.menu_book_outlined,
                          note: '+8.2% from last month',
                          iconColor: AppColors.terracotta,
                        ),
                      ),
                      SizedBox(
                        width: cardWidth,
                        child: const DashboardCard(
                          title: 'Total Customers',
                          value: '856',
                          icon: Icons.people_outline,
                          note: '+5.4% from last month',
                          iconColor: AppColors.oliveGreen,
                        ),
                      ),
                      SizedBox(
                        width: cardWidth,
                        child: const DashboardCard(
                          title: 'Total Sales',
                          value: '324',
                          icon: Icons.shopping_bag_outlined,
                          note: '+12.6% from last month',
                          iconColor: AppColors.terracotta,
                        ),
                      ),
                      SizedBox(
                        width: cardWidth,
                        child: const DashboardCard(
                          title: 'Total Revenue',
                          value: '\$12,840',
                          icon: Icons.payments_outlined,
                          note: '+9.1% from last month',
                          iconColor: AppColors.oliveGreen,
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 24),
              LayoutBuilder(
                builder: (context, sectionConstraints) {
                  if (sectionConstraints.maxWidth >= 1120) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 3,
                          child: RecentTransactions(
                            searchQuery: searchQuery,
                            onViewAll: () => onNavigate('Sales & Transactions'),
                          ),
                        ),
                        const SizedBox(width: 18),
                        Expanded(
                          flex: 2,
                          child: Column(
                            children: [
                              BestSellingBooks(
                                searchQuery: searchQuery,
                                onViewInventory: () =>
                                    onNavigate('Book Inventory'),
                              ),
                              const SizedBox(height: 18),
                              LowStockBooks(searchQuery: searchQuery),
                            ],
                          ),
                        ),
                      ],
                    );
                  }

                  return Column(
                    children: [
                      RecentTransactions(
                        searchQuery: searchQuery,
                        onViewAll: () => onNavigate('Sales & Transactions'),
                      ),
                      const SizedBox(height: 18),
                      BestSellingBooks(
                        searchQuery: searchQuery,
                        onViewInventory: () => onNavigate('Book Inventory'),
                      ),
                      const SizedBox(height: 18),
                      LowStockBooks(searchQuery: searchQuery),
                    ],
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ModuleOverview extends StatelessWidget {
  const _ModuleOverview({required this.page});

  final String page;

  @override
  Widget build(BuildContext context) {
    final isInventory = page == 'Book Inventory';
    final isCustomers = page == 'Customers';
    final description = isInventory
        ? 'A quick inventory snapshot. Detailed book management is handled by its assigned team.'
        : isCustomers
        ? 'A quick customer snapshot. Detailed customer management is handled by its assigned team.'
        : 'This area is reserved for its assigned team. Use the dashboard for bookstore summaries.';
    final summaryItems = isInventory
        ? const [('Books in catalog', '1,284'), ('Books to restock', '3')]
        : isCustomers
        ? const [('Registered customers', '856'), ('Transactions today', '24')]
        : const <(String, String)>[];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                page,
                style: const TextStyle(
                  color: AppColors.darkCoffee,
                  fontSize: 25,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                description,
                style: const TextStyle(
                  color: AppColors.oliveGreen,
                  fontSize: 13,
                ),
              ),
              if (summaryItems.isNotEmpty) ...[
                const SizedBox(height: 24),
                Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  children: [
                    for (final (label, value) in summaryItems)
                      SizedBox(
                        width: 260,
                        child: DashboardCard(
                          title: label,
                          value: value,
                          icon: isInventory
                              ? Icons.menu_book_outlined
                              : Icons.people_outline,
                          note: 'Summary from the bookstore dashboard',
                          iconColor: AppColors.oliveGreen,
                        ),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 24),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.info_outline, color: AppColors.terracotta),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Detailed module screens are not part of this admin dashboard.',
                        style: TextStyle(
                          color: AppColors.darkCoffee,
                          fontSize: 13,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SignedOutScreen extends StatelessWidget {
  const _SignedOutScreen({required this.onReturn});

  final VoidCallback onReturn;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 440),
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircleAvatar(
                  radius: 30,
                  backgroundColor: AppColors.warmBeige,
                  child: Icon(
                    Icons.logout,
                    color: AppColors.darkCoffee,
                    size: 26,
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'You’re signed out',
                  style: TextStyle(
                    color: AppColors.darkCoffee,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Your demo session has ended. Connect your authentication service here to revoke server-side sessions.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.oliveGreen,
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 22),
                FilledButton(
                  onPressed: onReturn,
                  child: const Text('Return to demo dashboard'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
