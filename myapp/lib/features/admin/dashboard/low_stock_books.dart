import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

class LowStockBooks extends StatelessWidget {
  const LowStockBooks({required this.searchQuery, super.key});

  final String searchQuery;

  static const _books = <_LowStockBook>[
    _LowStockBook('The Great Gatsby', 3),
    _LowStockBook('Dune', 5),
    _LowStockBook('The Alchemist', 7),
  ];

  @override
  Widget build(BuildContext context) {
    final normalizedQuery = searchQuery.trim().toLowerCase();
    final visibleBooks = _books
        .where(
          (book) =>
              normalizedQuery.isEmpty ||
              book.title.toLowerCase().contains(normalizedQuery),
        )
        .toList();

    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.darkCoffee.withValues(alpha: 0.05),
            blurRadius: 18,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Low Stock Books',
                  style: TextStyle(
                    color: AppColors.darkCoffee,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.terracotta.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Restock soon',
                  style: TextStyle(
                    color: AppColors.terracotta,
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          for (final book in visibleBooks)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 11),
              child: Row(
                children: [
                  const Icon(
                    Icons.menu_book_outlined,
                    color: AppColors.oliveGreen,
                    size: 19,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      book.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.darkCoffee,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    '${book.quantity} left',
                    style: const TextStyle(
                      color: AppColors.terracotta,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          if (visibleBooks.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 18),
              child: Text(
                'No low-stock books match your search.',
                style: TextStyle(color: AppColors.oliveGreen, fontSize: 11),
              ),
            ),
        ],
      ),
    );
  }
}

class _LowStockBook {
  const _LowStockBook(this.title, this.quantity);

  final String title;
  final int quantity;
}
