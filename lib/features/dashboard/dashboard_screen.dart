import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:gap/gap.dart';
import 'package:animate_do/animate_do.dart';
import 'package:intl/intl.dart';
import '../../core/mock/mock_data.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/transaction_provider.dart';
import '../../core/providers/budget_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/month_selector_widget.dart';
import '../../core/widgets/transaction_tile_widget.dart';
import '../../core/widgets/budget_progress_card_widget.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final summary = ref.watch(monthlySummaryProvider);
    final recentTxns =
        ref.watch(selectedMonthTransactionsProvider).take(5).toList();
    final budgets = ref.watch(expenseBudgetsProvider);
    final catSpending = ref.watch(categorySpendingProvider);
    final history = ref.watch(monthlyHistoryProvider);
    final selectedMonth = ref.watch(selectedMonthProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final textPrimary = isDark ? AppColors.textPrimary : AppColors.textDark;
    final cardColor = isDark ? AppColors.darkCard : AppColors.lightCard;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final divColor = isDark ? AppColors.darkDivider : AppColors.lightDivider;

    final compact = NumberFormat.compact(locale: 'id_ID');
    final fullFmt = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

    final hour = DateTime.now().hour;
    final greeting =
        hour < 12 ? 'Selamat Pagi' : hour < 17 ? 'Selamat Siang' : 'Selamat Malam';
    final firstName = (auth.currentUser?.name ?? 'Pengguna').split(' ').first;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // ── App Bar ────────────────────────────────────────────────────
          SliverAppBar(
            pinned: false,
            floating: true,
            backgroundColor: isDark ? AppColors.darkBg : AppColors.lightBg,
            expandedHeight: 72,
            flexibleSpace: FlexibleSpaceBar(
              background: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text('$greeting, $firstName! 👋',
                                style: TextStyle(
                                    color: textPrimary,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700)),
                            Text(MockData.familyName,
                                style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12)),
                          ],
                        ),
                      ),
                      // Notification bell
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: cardColor,
                          shape: BoxShape.circle,
                          border: Border.all(color: borderColor),
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Icon(Icons.notifications_outlined,
                                color: textPrimary, size: 22),
                            Positioned(
                              top: 9,
                              right: 9,
                              child: Container(
                                width: 7,
                                height: 7,
                                decoration: const BoxDecoration(
                                    color: AppColors.expense,
                                    shape: BoxShape.circle),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Gap(10),
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: const Color(0xFF4F8EF7),
                        child: Text(
                          auth.currentUser?.initials ?? 'AP',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Gap(4),
                const MonthSelectorWidget(),
                const Gap(20),

                // ── Hero Balance Card ─────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: FadeInDown(
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF3B6CF7), Color(0xFF6B3AED)],
                        ),
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF4F8EF7).withOpacity(0.38),
                            blurRadius: 28,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.account_balance_wallet_rounded,
                                  color: Colors.white60, size: 16),
                              const Gap(6),
                              Text(
                                DateFormat('MMMM yyyy', 'id_ID')
                                    .format(selectedMonth),
                                style: const TextStyle(
                                    color: Colors.white60, fontSize: 13),
                              ),
                            ],
                          ),
                          const Gap(2),
                          const Text('Saldo Bersih',
                              style: TextStyle(
                                  color: Colors.white54, fontSize: 12)),
                          const Gap(4),
                          Text(
                            fullFmt.format(summary.balance),
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 30,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.5),
                          ),
                          const Gap(18),
                          Container(
                              height: 1,
                              color: Colors.white.withOpacity(0.2)),
                          const Gap(16),
                          Row(
                            children: [
                              Expanded(
                                child: _StatCol(
                                  icon: Icons.arrow_circle_up_rounded,
                                  iconColor: const Color(0xFF4ADE80),
                                  label: 'Pemasukan',
                                  value: 'Rp ${compact.format(summary.income)}',
                                ),
                              ),
                              Container(
                                  width: 1,
                                  height: 40,
                                  color: Colors.white.withOpacity(0.2)),
                              Expanded(
                                child: _StatCol(
                                  icon: Icons.arrow_circle_down_rounded,
                                  iconColor: const Color(0xFFF87171),
                                  label: 'Pengeluaran',
                                  value:
                                      'Rp ${compact.format(summary.expense)}',
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const Gap(28),

                // ── Analytics: Pie Chart ──────────────────────────────────
                _SectionHeader(title: 'Analisis Pengeluaran', isDark: isDark),
                const Gap(12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _PieCard(catSpending: catSpending, isDark: isDark),
                ),
                const Gap(14),

                // ── Analytics: Bar Chart ──────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _BarCard(history: history, isDark: isDark),
                ),
                const Gap(28),

                // ── Budget Progress ───────────────────────────────────────
                _SectionHeader(title: 'Anggaran Bulan Ini', isDark: isDark),
                const Gap(10),
                SizedBox(
                  height: 132,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.only(left: 20, right: 8),
                    itemCount: budgets.length,
                    itemBuilder: (_, i) => Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: BudgetProgressCard(
                          category: budgets[i],
                          spent: catSpending[budgets[i].id] ?? 0),
                    ),
                  ),
                ),
                const Gap(28),

                // ── Recent Transactions ───────────────────────────────────
                _SectionHeader(title: 'Transaksi Terakhir', isDark: isDark),
                const Gap(10),
                if (recentTxns.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(20),
                    child: Center(
                        child: Text('Belum ada transaksi bulan ini',
                            style: TextStyle(color: AppColors.textSecondary))),
                  )
                else
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 20),
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: borderColor),
                    ),
                    child: Column(
                      children: recentTxns.asMap().entries.map((e) {
                        final i = e.key;
                        final txn = e.value;
                        return Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              child: TransactionTile(transaction: txn),
                            ),
                            if (i < recentTxns.length - 1)
                              Divider(
                                  height: 1,
                                  indent: 64,
                                  color: divColor),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
                const Gap(100),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Helpers ──────────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String title;
  final bool isDark;
  const _SectionHeader({required this.title, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Text(title,
          style: TextStyle(
            color: isDark ? AppColors.textPrimary : AppColors.textDark,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          )),
    );
  }
}

class _StatCol extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  const _StatCol(
      {required this.icon,
      required this.iconColor,
      required this.label,
      required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, color: iconColor, size: 18),
          const Gap(4),
          Text(label,
              style:
                  const TextStyle(color: Colors.white60, fontSize: 12)),
        ]),
        const Gap(4),
        Text(value,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700)),
      ],
    );
  }
}

// ── Pie Chart ─────────────────────────────────────────────────────────────────
class _PieCard extends StatefulWidget {
  final Map<String, double> catSpending;
  final bool isDark;
  const _PieCard({required this.catSpending, required this.isDark});

  @override
  State<_PieCard> createState() => _PieCardState();
}

class _PieCardState extends State<_PieCard> {
  int _touched = -1;

  static const _colors = {
    'cat_food': AppColors.catFood,
    'cat_transport': AppColors.catTransport,
    'cat_bills': AppColors.catBills,
    'cat_entertainment': AppColors.catEntertainment,
    'cat_health': AppColors.catHealth,
    'cat_shopping': AppColors.catShopping,
    'cat_other': AppColors.catOther,
  };
  static const _names = {
    'cat_food': 'Makanan',
    'cat_transport': 'Transport',
    'cat_bills': 'Tagihan',
    'cat_entertainment': 'Hiburan',
    'cat_health': 'Kesehatan',
    'cat_shopping': 'Belanja',
    'cat_other': 'Lainnya',
  };

  @override
  Widget build(BuildContext context) {
    final spending = widget.catSpending;
    final cardColor =
        widget.isDark ? AppColors.darkCard : AppColors.lightCard;
    final borderColor =
        widget.isDark ? AppColors.darkBorder : AppColors.lightBorder;

    if (spending.isEmpty) {
      return Container(
        height: 140,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor),
        ),
        child: const Text('Tidak ada pengeluaran bulan ini',
            style: TextStyle(color: AppColors.textSecondary)),
      );
    }

    final total = spending.values.fold(0.0, (s, v) => s + v);
    final entries =
        spending.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final top = entries.take(5).toList();
    if (entries.length > 5) {
      final rest =
          entries.skip(5).fold(0.0, (s, e) => s + e.value);
      top.add(MapEntry('cat_other', rest));
    }
    final compact = NumberFormat.compact(locale: 'id_ID');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 160,
            height: 160,
            child: PieChart(PieChartData(
              pieTouchData: PieTouchData(
                touchCallback: (event, resp) => setState(() {
                  _touched = (!event.isInterestedForInteractions ||
                          resp?.touchedSection == null)
                      ? -1
                      : resp!.touchedSection!.touchedSectionIndex;
                }),
              ),
              sections: top.asMap().entries.map((e) {
                final i = e.key;
                final catId = e.value.key;
                final val = e.value.value;
                final isTouched = i == _touched;
                final color = _colors[catId] ?? AppColors.catOther;
                return PieChartSectionData(
                  color: color,
                  value: val,
                  title: isTouched ? '${(val / total * 100).round()}%' : '',
                  radius: isTouched ? 54 : 46,
                  titleStyle: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white),
                );
              }).toList(),
              centerSpaceRadius: 34,
              centerSpaceColor: cardColor,
              sectionsSpace: 2,
            )),
          ),
          const Gap(16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: top.map((e) {
                final catId = e.key;
                final val = e.value;
                final pct = total > 0 ? (val / total * 100).round() : 0;
                final color = _colors[catId] ?? AppColors.catOther;
                final name = _names[catId] ?? 'Lainnya';
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                              color: color, shape: BoxShape.circle)),
                      const Gap(8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(name,
                                style: TextStyle(
                                    color: widget.isDark
                                        ? AppColors.textPrimary
                                        : AppColors.textDark,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500)),
                            Text('Rp ${compact.format(val)}',
                                style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 10)),
                          ],
                        ),
                      ),
                      Text('$pct%',
                          style: TextStyle(
                              color: color,
                              fontSize: 11,
                              fontWeight: FontWeight.w700)),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Bar Chart ─────────────────────────────────────────────────────────────────
class _BarCard extends StatelessWidget {
  final List<MonthData> history;
  final bool isDark;
  const _BarCard({required this.history, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final cardColor = isDark ? AppColors.darkCard : AppColors.lightCard;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final gridColor =
        isDark ? AppColors.darkBorder : const Color(0xFFE2E8F0);

    double maxVal = 1;
    for (final m in history) {
      if (m.income > maxVal) maxVal = m.income;
      if (m.expense > maxVal) maxVal = m.expense;
    }
    final compact = NumberFormat.compact(locale: 'id_ID');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Pemasukan vs Pengeluaran (6 Bln)',
              style: TextStyle(
                  color: isDark ? AppColors.textPrimary : AppColors.textDark,
                  fontSize: 13,
                  fontWeight: FontWeight.w600)),
          const Gap(6),
          Row(
            children: [
              _dot(AppColors.income, 'Pemasukan'),
              const Gap(16),
              _dot(AppColors.expense, 'Pengeluaran'),
            ],
          ),
          const Gap(14),
          SizedBox(
            height: 160,
            child: BarChart(BarChartData(
              alignment: BarChartAlignment.spaceAround,
              maxY: maxVal * 1.2,
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: maxVal / 4,
                getDrawingHorizontalLine: (_) => FlLine(
                    color: gridColor, strokeWidth: 1, dashArray: [4, 4]),
              ),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                topTitles:
                    const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles:
                    const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 36,
                    interval: maxVal / 4,
                    getTitlesWidget: (v, _) => Text(compact.format(v),
                        style: const TextStyle(
                            color: AppColors.textSecondary, fontSize: 9)),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 20,
                    getTitlesWidget: (v, _) {
                      final idx = v.toInt();
                      if (idx < 0 || idx >= history.length) {
                        return const SizedBox.shrink();
                      }
                      return Text(
                        DateFormat('MMM', 'id_ID').format(history[idx].month),
                        style: const TextStyle(
                            color: AppColors.textSecondary, fontSize: 10),
                      );
                    },
                  ),
                ),
              ),
              barGroups: history.asMap().entries.map((e) {
                return BarChartGroupData(
                  x: e.key,
                  barsSpace: 4,
                  barRods: [
                    BarChartRodData(
                      toY: e.value.income,
                      color: AppColors.income,
                      width: 10,
                      borderRadius:
                          const BorderRadius.vertical(top: Radius.circular(4)),
                    ),
                    BarChartRodData(
                      toY: e.value.expense,
                      color: AppColors.expense,
                      width: 10,
                      borderRadius:
                          const BorderRadius.vertical(top: Radius.circular(4)),
                    ),
                  ],
                );
              }).toList(),
            )),
          ),
        ],
      ),
    );
  }

  Widget _dot(Color color, String label) => Row(children: [
        Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
                color: color, borderRadius: BorderRadius.circular(2))),
        const Gap(4),
        Text(label,
            style:
                const TextStyle(color: AppColors.textSecondary, fontSize: 11)),
      ]);
}
