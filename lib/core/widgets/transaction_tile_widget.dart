import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:intl/intl.dart';
import '../models/app_transaction.dart';
import '../theme/app_colors.dart';
import 'category_icon_widget.dart';

class TransactionTile extends StatelessWidget {
  final AppTransaction transaction;
  final VoidCallback? onDelete;

  const TransactionTile({super.key, required this.transaction, this.onDelete});

  static final _fmt = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isIncome = transaction.type == TransactionType.income;
    final textColor = isDark ? AppColors.textPrimary : AppColors.textDark;
    final subColor = isDark ? AppColors.textSecondary : AppColors.textDarkSecondary;
    final timeStr = DateFormat('HH:mm').format(transaction.date);

    Widget tile = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      child: Row(
        children: [
          CategoryIconWidget(categoryId: transaction.categoryId),
          const Gap(12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  transaction.title,
                  style: TextStyle(color: textColor, fontSize: 14, fontWeight: FontWeight.w600),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (transaction.note != null && transaction.note!.isNotEmpty)
                  Text(
                    transaction.note!,
                    style: TextStyle(color: subColor, fontSize: 12),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  )
                else
                  Text(timeStr, style: TextStyle(color: subColor, fontSize: 12)),
              ],
            ),
          ),
          const Gap(8),
          Text(
            '${isIncome ? '+' : '-'}${_fmt.format(transaction.amount)}',
            style: TextStyle(
              color: isIncome ? AppColors.income : AppColors.expense,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );

    if (onDelete == null) return tile;

    return Dismissible(
      key: Key(transaction.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDelete!(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: AppColors.expense.withOpacity(0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.delete_rounded, color: AppColors.expense),
      ),
      child: tile,
    );
  }
}
