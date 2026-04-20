import 'package:flutter/material.dart';
import '../mock/mock_data.dart';
import '../models/budget_category.dart';

class CategoryIconWidget extends StatelessWidget {
  final String categoryId;
  final double size;

  const CategoryIconWidget({super.key, required this.categoryId, this.size = 44});

  static BudgetCategory? _cat(String id) {
    try {
      return MockData.budgetCategories.firstWhere((c) => c.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cat = _cat(categoryId);
    final color = cat?.color ?? const Color(0xFF94A3B8);
    final icon = cat?.icon ?? Icons.more_horiz_rounded;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      child: Icon(icon, color: color, size: size * 0.48),
    );
  }
}
