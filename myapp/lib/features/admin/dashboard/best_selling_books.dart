import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

class BestSellingBooks extends StatelessWidget {
  const BestSellingBooks({
    required this.searchQuery,
    required this.onViewInventory,
    super.key,
  });

  final String searchQuery;
  final VoidCallback onViewInventory;

  static const _books = <_BookSales>[
    _BookSales('The Midnight Library', 'Matt Haig', 128, AppColors.darkCoffee),
    _BookSales(
      'Lessons in Chemistry',
      'Bonnie Garmus',
      96,
      AppColors.terracotta,
    ),
    _BookSales('The Book Thief', 'Markus Zusak', 82, AppColors.oliveGreen),
    _BookSales('Pride and Prejudice', 'Jane Austen', 74, AppColors.warmBeige),
  ];

  @override
  Widget build(BuildContext context) {
    final normalizedQuery = searchQuery.trim().toLowerCase();
    final visibleBooks = _books.where((book) {
      return normalizedQuery.isEmpty ||
          book.title.toLowerCase().contains(normalizedQuery) ||
          book.author.toLowerCase().contains(normalizedQuery);
    }).toList();

    return _BooksCard(
      title: 'Best-Selling Books',
      trailing: TextButton(
        onPressed: onViewInventory,
        child: const Text('Inventory'),
      ),
      child: Column(
        children: [
          for (final book in visibleBooks) ...[
            _BookSalesRow(book: book),
            if (book != visibleBooks.last)
              const Divider(height: 1, color: AppColors.warmBeige),
          ],
          if (visibleBooks.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Text(
                'No books match your search.',
                style: TextStyle(color: AppColors.oliveGreen, fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }
}

class _BookSales {
  const _BookSales(this.title, this.author, this.copiesSold, this.coverColor);

  final String title;
  final String author;
  final int copiesSold;
  final Color coverColor;
}

class _BookSalesRow extends StatelessWidget {
  const _BookSalesRow({required this.book});

  final _BookSales book;

  @override
  Widget build(BuildContext context) {
    final coverForeground = book.coverColor == AppColors.warmBeige
        ? AppColors.darkCoffee
        : AppColors.white;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 48,
            decoration: BoxDecoration(
              color: book.coverColor,
              borderRadius: BorderRadius.circular(5),
            ),
            child: Icon(
              Icons.menu_book_rounded,
              color: coverForeground,
              size: 21,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  book.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.darkCoffee,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  book.author,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.oliveGreen,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${book.copiesSold} sold',
            style: const TextStyle(
              color: AppColors.oliveGreen,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _BooksCard extends StatelessWidget {
  const _BooksCard({
    required this.title,
    required this.trailing,
    required this.child,
  });

  final String title;
  final Widget trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) {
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
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.darkCoffee,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              trailing,
            ],
          ),
          child,
        ],
      ),
    );
  }
}
