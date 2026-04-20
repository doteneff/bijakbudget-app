import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:gap/gap.dart';
import 'package:intl/intl.dart';
import '../../core/models/app_transaction.dart';
import '../../core/providers/transaction_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/month_selector_widget.dart';
import '../../core/widgets/transaction_tile_widget.dart';

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() =>
      _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this)
      ..addListener(() {
        if (!_tabs.indexIsChanging) setState(() => _tab = _tabs.index);
      });
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final allTxns = ref.watch(selectedMonthTransactionsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? AppColors.textPrimary : AppColors.textDark;
    final primary = isDark ? AppColors.primary : AppColors.primaryDark;
    final cardColor = isDark ? AppColors.darkCard : AppColors.lightCard;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    final filtered = switch (_tab) {
      1 => allTxns.where((t) => t.type == TransactionType.income).toList(),
      2 => allTxns.where((t) => t.type == TransactionType.expense).toList(),
      _ => allTxns,
    };

    final groups = _groupByDate(filtered);

    return Scaffold(
      body: NestedScrollView(
        headerSliverBuilder: (_, __) => [
          SliverAppBar(
            pinned: true,
            floating: false,
            backgroundColor: isDark ? AppColors.darkBg : AppColors.lightBg,
            title: Text('Transaksi',
                style: TextStyle(
                    color: textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.w700)),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(96),
              child: Column(
                children: [
                  const MonthSelectorWidget(),
                  const Gap(8),
                  Container(
                    margin: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 4),
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: borderColor),
                    ),
                    child: TabBar(
                      controller: _tabs,
                      tabs: const [
                        Tab(text: 'Semua'),
                        Tab(text: 'Pemasukan'),
                        Tab(text: 'Pengeluaran'),
                      ],
                      labelColor: primary,
                      unselectedLabelColor: AppColors.textSecondary,
                      labelStyle: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 13),
                      unselectedLabelStyle: const TextStyle(
                          fontWeight: FontWeight.w400, fontSize: 13),
                      indicator: BoxDecoration(
                        color: primary.withOpacity(0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      indicatorSize: TabBarIndicatorSize.tab,
                      dividerColor: Colors.transparent,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        body: filtered.isEmpty
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.receipt_long_outlined,
                        color: AppColors.textSecondary, size: 56),
                    const Gap(12),
                    const Text('Tidak ada transaksi',
                        style:
                            TextStyle(color: AppColors.textSecondary)),
                  ],
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 100),
                itemCount: groups.length,
                itemBuilder: (_, i) => _DateGroup(
                  group: groups[i],
                  isDark: isDark,
                  onDelete: (id) =>
                      ref.read(transactionProvider.notifier).delete(id),
                ),
              ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/add-transaction'),
        backgroundColor: isDark ? AppColors.primary : AppColors.primaryDark,
        child: const Icon(Icons.add_rounded, color: Colors.white, size: 28),
      ),
    );
  }

  List<_Group> _groupByDate(List<AppTransaction> txns) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final Map<String, List<AppTransaction>> map = {};
    final Map<String, DateTime> dates = {};

    for (final t in txns) {
      final day = DateTime(t.date.year, t.date.month, t.date.day);
      final label = day == today
          ? 'Hari Ini'
          : day == yesterday
              ? 'Kemarin'
              : DateFormat('d MMMM yyyy', 'id_ID').format(t.date);
      map.putIfAbsent(label, () => []).add(t);
      dates.putIfAbsent(label, () => day);
    }

    return map.entries
        .map((e) => _Group(label: e.key, txns: e.value, date: dates[e.key]!))
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }
}

class _Group {
  final String label;
  final List<AppTransaction> txns;
  final DateTime date;
  const _Group({required this.label, required this.txns, required this.date});
}

class _DateGroup extends StatelessWidget {
  final _Group group;
  final bool isDark;
  final void Function(String) onDelete;

  const _DateGroup(
      {required this.group, required this.isDark, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final cardColor = isDark ? AppColors.darkCard : AppColors.lightCard;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final divColor = isDark ? AppColors.darkDivider : AppColors.lightDivider;
    final compact = NumberFormat.compact(locale: 'id_ID');

    final income = group.txns
        .where((t) => t.type == TransactionType.income)
        .fold(0.0, (s, t) => s + t.amount);
    final expense = group.txns
        .where((t) => t.type == TransactionType.expense)
        .fold(0.0, (s, t) => s + t.amount);
    final net = income - expense;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: [
              Text(group.label,
                  style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.2)),
              const Spacer(),
              Text(
                net >= 0
                    ? '+Rp ${compact.format(net)}'
                    : '-Rp ${compact.format(net.abs())}',
                style: TextStyle(
                    color: net >= 0 ? AppColors.income : AppColors.expense,
                    fontSize: 12,
                    fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor),
          ),
          child: Column(
            children: group.txns.asMap().entries.map((e) {
              final i = e.key;
              final txn = e.value;
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: TransactionTile(
                        transaction: txn, onDelete: () => onDelete(txn.id)),
                  ),
                  if (i < group.txns.length - 1)
                    Divider(
                        height: 1, indent: 64, color: divColor),
                ],
              );
            }).toList(),
          ),
        ),
        const Gap(18),
      ],
    );
  }
}
