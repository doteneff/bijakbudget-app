import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:intl/intl.dart';
import '../models/budget_category.dart';
import '../theme/app_colors.dart';

class BudgetProgressCard extends StatelessWidget {
  final BudgetCategory category;
  final double spent;

  const BudgetProgressCard({super.key, required this.category, required this.spent});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final progress =
        category.monthlyLimit > 0 ? (spent / category.monthlyLimit).clamp(0.0, 1.0) : 0.0;
    final pct = (progress * 100).round();

    Color barColor;
    if (pct >= 90) {
      barColor = AppColors.expense;
    } else if (pct >= 70) {
      barColor = AppColors.warning;
    } else {
      barColor = category.color;
    }

    final compact = NumberFormat.compact(locale: 'id_ID');

    return Container(
      width: 156,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: category.color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(category.icon, color: category.color, size: 16),
              ),
              const Gap(8),
              Expanded(
                child: Text(
                  category.name,
                  style: TextStyle(
                    color: isDark ? AppColors.textPrimary : AppColors.textDark,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const Gap(10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: isDark ? AppColors.darkBorder : AppColors.lightBorder,
              valueColor: AlwaysStoppedAnimation<Color>(barColor),
            ),
          ),
          const Gap(6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Rp ${compact.format(spent)}',
                style: TextStyle(
                  color: isDark ? AppColors.textSecondary : AppColors.textDarkSecondary,
                  fontSize: 11,
                ),
              ),
              Text(
                '$pct%',
                style: TextStyle(
                  color: barColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
