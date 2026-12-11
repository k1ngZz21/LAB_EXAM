import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

class RecentTransactions extends StatelessWidget {
  const RecentTransactions({
    required this.searchQuery,
    required this.onViewAll,
    super.key,
  });

  final String searchQuery;
  final VoidCallback onViewAll;

  static const _transactions = <_Transaction>[
    _Transaction(
      'BK-2024-1082',
      'Olivia Bennett',
      'Today, 10:42 AM',
      '\$86.50',
      'Paid',
    ),
    _Transaction(
      'BK-2024-1081',
      'Noah Williams',
      'Today, 09:18 AM',
      '\$42.00',
      'Paid',
    ),
    _Transaction(
      'BK-2024-1080',
      'Amelia Garcia',
      'Yesterday',
      '\$124.75',
      'Pending',
    ),
    _Transaction(
      'BK-2024-1079',
      'Liam Thompson',
      'Yesterday',
      '\$28.99',
      'Paid',
    ),
    _Transaction(
      'BK-2024-1078',
      'Sophia Martinez',
      'Dec 08, 2024',
      '\$64.25',
      'Paid',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final normalizedQuery = searchQuery.trim().toLowerCase();
    final visibleTransactions = _transactions.where((transaction) {
      return normalizedQuery.isEmpty ||
          transaction.id.toLowerCase().contains(normalizedQuery) ||
          transaction.customer.toLowerCase().contains(normalizedQuery) ||
          transaction.status.toLowerCase().contains(normalizedQuery);
    }).toList();

    return _SectionCard(
      title: 'Recent Transactions',
      subtitle: 'A quick look at your latest orders',
      action: TextButton(onPressed: onViewAll, child: const Text('View all')),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: 630,
          child: Column(
            children: [
              const _TransactionRow(
                isHeader: true,
                transaction: _Transaction(
                  'Transaction ID',
                  'Customer',
                  'Date',
                  'Total',
                  'Status',
                ),
              ),
              for (final transaction in visibleTransactions)
                _TransactionRow(transaction: transaction),
              if (visibleTransactions.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 28),
                  child: Text(
                    'No transactions match your search.',
                    style: TextStyle(color: AppColors.oliveGreen),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Transaction {
  const _Transaction(
    this.id,
    this.customer,
    this.date,
    this.total,
    this.status,
  );

  final String id;
  final String customer;
  final String date;
  final String total;
  final String status;
}

class _TransactionRow extends StatelessWidget {
  const _TransactionRow({required this.transaction, this.isHeader = false});

  final _Transaction transaction;
  final bool isHeader;

  @override
  Widget build(BuildContext context) {
    const textStyle = TextStyle(
      color: AppColors.darkCoffee,
      fontSize: 11,
      fontWeight: FontWeight.w600,
    );

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 13),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.warmBeige)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 148,
            child: Text(
              transaction.id,
              style: isHeader
                  ? textStyle.copyWith(color: AppColors.oliveGreen)
                  : textStyle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          SizedBox(
            width: 136,
            child: Text(
              transaction.customer,
              style: isHeader
                  ? textStyle.copyWith(color: AppColors.oliveGreen)
                  : textStyle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          SizedBox(
            width: 116,
            child: Text(
              transaction.date,
              style: isHeader
                  ? textStyle.copyWith(color: AppColors.oliveGreen)
                  : textStyle.copyWith(
                      color: AppColors.oliveGreen,
                      fontWeight: FontWeight.w400,
                    ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          SizedBox(
            width: 95,
            child: Text(
              transaction.total,
              style: isHeader
                  ? textStyle.copyWith(color: AppColors.oliveGreen)
                  : textStyle,
            ),
          ),
          SizedBox(
            width: 85,
            child: isHeader
                ? Text(
                    transaction.status,
                    style: textStyle.copyWith(color: AppColors.oliveGreen),
                  )
                : _PaymentStatus(status: transaction.status),
          ),
        ],
      ),
    );
  }
}

class _PaymentStatus extends StatelessWidget {
  const _PaymentStatus({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final isPaid = status == 'Paid';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: (isPaid ? AppColors.oliveGreen : AppColors.terracotta)
            .withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: isPaid ? AppColors.oliveGreen : AppColors.terracotta,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.subtitle,
    required this.action,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget action;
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
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
      child: Column(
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
                        color: AppColors.darkCoffee,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: AppColors.oliveGreen,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              action,
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
