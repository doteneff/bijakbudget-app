import 'package:flutter/material.dart';

class BudgetCategory {
  final String id;
  final String name;
  final IconData icon;
  final Color color;
  final double monthlyLimit;
  final bool isIncome;

  const BudgetCategory({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    required this.monthlyLimit,
    this.isIncome = false,
  });
}
