import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

class CustomAppBar extends StatelessWidget {
  const CustomAppBar({
    required this.title,
    required this.adminName,
    required this.onSearchChanged,
    required this.onProfileTap,
    required this.onLogout,
    required this.onNotificationsTap,
    this.onMenuTap,
    super.key,
  });

  final String title;
  final String adminName;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onProfileTap;
  final VoidCallback onLogout;
  final VoidCallback onNotificationsTap;
  final VoidCallback? onMenuTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 76,
      padding: const EdgeInsets.symmetric(horizontal: 28),
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(bottom: BorderSide(color: AppColors.warmBeige)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final showSearch = constraints.maxWidth >= 680;
          final showName = constraints.maxWidth >= 520;

          return Row(
            children: [
              if (onMenuTap != null) ...[
                IconButton(
                  onPressed: onMenuTap,
                  tooltip: 'Open navigation',
                  icon: const Icon(Icons.menu),
                ),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  title,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.darkCoffee,
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Spacer(),
              if (showSearch) ...[
                SizedBox(
                  width: constraints.maxWidth >= 900 ? 280 : 210,
                  height: 42,
                  child: TextField(
                    onChanged: onSearchChanged,
                    textInputAction: TextInputAction.search,
                    decoration: const InputDecoration(
                      hintText: 'Search books, customers...',
                      prefixIcon: Icon(Icons.search, size: 19),
                      contentPadding: EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              IconButton(
                onPressed: onNotificationsTap,
                tooltip: 'Notifications',
                icon: const Icon(Icons.notifications_none_outlined),
              ),
              const SizedBox(width: 5),
              PopupMenuButton<String>(
                tooltip: 'Admin options',
                onSelected: (value) {
                  if (value == 'profile') {
                    onProfileTap();
                  } else {
                    onLogout();
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: 'profile',
                    child: ListTile(
                      leading: Icon(Icons.person_outline),
                      title: Text('My profile'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  PopupMenuItem(
                    value: 'logout',
                    child: ListTile(
                      leading: Icon(Icons.logout),
                      title: Text('Logout'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ],
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: AppColors.warmBeige,
                      child: Text(
                        _initials(adminName),
                        style: const TextStyle(
                          color: AppColors.darkCoffee,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (showName) ...[
                      const SizedBox(width: 9),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 130),
                        child: Text(
                          adminName,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.darkCoffee,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 2),
                      const Icon(
                        Icons.keyboard_arrow_down,
                        color: AppColors.oliveGreen,
                        size: 19,
                      ),
                    ],
                    const SizedBox(width: 2),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length > 1) {
      return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    }
    return name.isEmpty ? 'A' : name[0].toUpperCase();
  }
}
