import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../providers/transaction_provider.dart';
import '../theme/app_colors.dart';

class MonthSelectorWidget extends ConsumerWidget {
  const MonthSelectorWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(selectedMonthProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = isDark ? AppColors.primary : AppColors.primaryDark;

    // Show last 12 months from Apr 2026
    const anchor = 4; // April
    const anchorYear = 2026;
    final months = List.generate(
      12,
      (i) => DateTime(anchorYear, anchor - (11 - i)),
    );

    return SizedBox(
      height: 38,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: months.length,
        itemBuilder: (context, index) {
          final month = months[index];
          final isSelected =
              month.year == selected.year && month.month == selected.month;
          // Only the last 3 months have data
          final hasData = index >= 9;

          return GestureDetector(
            onTap: () => ref.read(selectedMonthProvider.notifier).state = month,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected
                    ? primary
                    : (isDark ? AppColors.darkCard : AppColors.lightCard),
                borderRadius: BorderRadius.circular(20),
                border: isSelected
                    ? null
                    : Border.all(
                        color: isDark
                            ? AppColors.darkBorder
                            : AppColors.lightBorder,
                      ),
              ),
              child: Text(
                DateFormat('MMM yy').format(month),
                style: TextStyle(
                  color: isSelected
                      ? Colors.white
                      : (hasData
                          ? (isDark ? AppColors.textPrimary : AppColors.textDark)
                          : AppColors.textSecondary),
                  fontSize: 12,
                  fontWeight:
                      isSelected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
