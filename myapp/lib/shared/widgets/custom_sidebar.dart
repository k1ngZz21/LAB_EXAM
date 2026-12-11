import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

class CustomSidebar extends StatelessWidget {
  const CustomSidebar({
    required this.selectedPage,
    required this.onNavigate,
    required this.onLogout,
    super.key,
  });

  final String selectedPage;
  final ValueChanged<String> onNavigate;
  final VoidCallback onLogout;

  static const _destinations = <(String, IconData)>[
    ('Dashboard', Icons.space_dashboard_outlined),
    ('Book Inventory', Icons.menu_book_outlined),
    ('Categories', Icons.category_outlined),
    ('Sales & Transactions', Icons.point_of_sale_outlined),
    ('Customers', Icons.people_outline),
    ('Reports', Icons.bar_chart_outlined),
    ('User Management', Icons.manage_accounts_outlined),
    ('Settings', Icons.settings_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 256,
      color: AppColors.darkCoffee,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 24, 18, 24),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppColors.warmBeige,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: const Icon(
                      Icons.local_library_outlined,
                      color: AppColors.darkCoffee,
                      size: 25,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Bookstore',
                          style: TextStyle(
                            color: AppColors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'A Modern Bookstore',
                          style: TextStyle(
                            color: AppColors.warmBeige,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Divider(color: AppColors.oliveGreen, height: 1),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(22, 22, 22, 10),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'WORKSPACE',
                  style: TextStyle(
                    color: AppColors.warmBeige,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.4,
                  ),
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  for (final (label, icon) in _destinations)
                    _NavigationItem(
                      label: label,
                      icon: icon,
                      selected: selectedPage == label,
                      onTap: () => onNavigate(label),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 18),
              child: _NavigationItem(
                label: 'Logout',
                icon: Icons.logout,
                selected: false,
                onTap: onLogout,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavigationItem extends StatelessWidget {
  const _NavigationItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foregroundColor = selected
        ? AppColors.darkCoffee
        : AppColors.warmBeige;

    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Material(
        color: selected ? AppColors.warmBeige : Colors.transparent,
        borderRadius: BorderRadius.circular(11),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(11),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Row(
              children: [
                Icon(icon, size: 19, color: foregroundColor),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      color: foregroundColor,
                      fontSize: 13,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
                if (selected)
                  const Icon(
                    Icons.chevron_right,
                    color: AppColors.darkCoffee,
                    size: 18,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
