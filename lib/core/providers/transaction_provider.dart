import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../mock/mock_data.dart';
import '../models/app_transaction.dart';

// ── Selected month ─────────────────────────────────────────────────────────
final selectedMonthProvider = StateProvider<DateTime>((ref) => DateTime(2026, 4));

// ── All transactions ───────────────────────────────────────────────────────
final transactionProvider =
    StateNotifierProvider<TransactionNotifier, List<AppTransaction>>(
        (ref) => TransactionNotifier());

class TransactionNotifier extends StateNotifier<List<AppTransaction>> {
  TransactionNotifier() : super(List.from(MockData.transactions));

  static int _counter = 200;

  void add(AppTransaction t) {
    final newT = t.copyWith(id: 'txn_${++_counter}');
    state = [newT, ...state];
  }

  void delete(String id) => state = state.where((t) => t.id != id).toList();

  void update(AppTransaction updated) =>
      state = state.map((t) => t.id == updated.id ? updated : t).toList();
}

// ── Derived: transactions for selected month, newest first ─────────────────
final selectedMonthTransactionsProvider = Provider<List<AppTransaction>>((ref) {
  final all = ref.watch(transactionProvider);
  final month = ref.watch(selectedMonthProvider);
  return all
      .where((t) => t.date.year == month.year && t.date.month == month.month)
      .toList()
    ..sort((a, b) => b.date.compareTo(a.date));
});

// ── Derived: monthly summary ───────────────────────────────────────────────
class MonthlySummary {
  final double income;
  final double expense;
  double get balance => income - expense;
  const MonthlySummary({required this.income, required this.expense});
}

final monthlySummaryProvider = Provider<MonthlySummary>((ref) {
  final txns = ref.watch(selectedMonthTransactionsProvider);
  final income = txns
      .where((t) => t.type == TransactionType.income)
      .fold(0.0, (s, t) => s + t.amount);
  final expense = txns
      .where((t) => t.type == TransactionType.expense)
      .fold(0.0, (s, t) => s + t.amount);
  return MonthlySummary(income: income, expense: expense);
});

// ── Derived: spending per category for selected month ──────────────────────
final categorySpendingProvider = Provider<Map<String, double>>((ref) {
  final txns = ref.watch(selectedMonthTransactionsProvider);
  final Map<String, double> result = {};
  for (final t in txns) {
    if (t.type == TransactionType.expense) {
      result[t.categoryId] = (result[t.categoryId] ?? 0) + t.amount;
    }
  }
  return result;
});

// ── Derived: 6-month history for bar chart ────────────────────────────────
class MonthData {
  final DateTime month;
  final double income;
  final double expense;
  const MonthData({required this.month, required this.income, required this.expense});
}

final monthlyHistoryProvider = Provider<List<MonthData>>((ref) {
  final all = ref.watch(transactionProvider);
  final anchor = DateTime(2026, 4);
  return List.generate(6, (i) {
    final m = DateTime(anchor.year, anchor.month - (5 - i));
    final txns = all.where(
        (t) => t.date.year == m.year && t.date.month == m.month);
    final income = txns
        .where((t) => t.type == TransactionType.income)
        .fold(0.0, (s, t) => s + t.amount);
    final expense = txns
        .where((t) => t.type == TransactionType.expense)
        .fold(0.0, (s, t) => s + t.amount);
    return MonthData(month: m, income: income, expense: expense);
  });
});
