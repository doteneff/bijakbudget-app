import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../mock/mock_data.dart';
import '../models/budget_category.dart';

final budgetProvider =
    StateNotifierProvider<BudgetNotifier, List<BudgetCategory>>(
        (ref) => BudgetNotifier());

class BudgetNotifier extends StateNotifier<List<BudgetCategory>> {
  BudgetNotifier() : super(List.from(MockData.budgetCategories));

  void add(BudgetCategory c) => state = [...state, c];
  void remove(String id) => state = state.where((c) => c.id != id).toList();
  void update(BudgetCategory updated) =>
      state = state.map((c) => c.id == updated.id ? updated : c).toList();
}

// Expense-only categories with a budget limit
final expenseBudgetsProvider = Provider<List<BudgetCategory>>((ref) =>
    ref.watch(budgetProvider).where((c) => !c.isIncome && c.monthlyLimit > 0).toList());
