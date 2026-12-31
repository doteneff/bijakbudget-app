import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/format.dart';
import '../../core/models/models.dart';
import '../../core/providers/data_providers.dart';
import '../../core/providers/session_provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/tab_page.dart';
import '../../core/widgets/ui.dart';
import '../transactions/transaction_detail.dart';
import '../bills/bills_section.dart';
import 'budget_sheet.dart';

int _daysInMonth(DateTime d) => DateTime(d.year, d.month + 1, 0).day;

/// Budget position and spending for one day: today by default, or any chosen date.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final date = ref.watch(selectedDateProvider);
    final isToday = date == dateOnly(DateTime.now());

    void select(DateTime d) =>
        ref.read(selectedDateProvider.notifier).state = dateOnly(d);

    Future<void> pick() async {
      final picked = await pickDate(context, 'Cek anggaran pada tanggal', date);
      if (picked != null) select(picked);
    }

    final name = ref.watch(sessionProvider.select((s) => s.user?.name)) ?? '';

    return TabPage(
      title: 'Hai, ${name.trim().split(RegExp(r'\s+')).first}',
      children: [
        ArrowPicker(
          label: isToday ? 'Hari ini, ${shortDate(date)}' : mediumDate(date),
          previousTooltip: 'Hari sebelumnya',
          nextTooltip: 'Hari berikutnya',
          onPrevious: () =>
              select(DateTime(date.year, date.month, date.day - 1)),
          onNext: () => select(DateTime(date.year, date.month, date.day + 1)),
          onTap: pick,
          onReset: isToday ? null : () => select(DateTime.now()),
        ),
        AsyncView(
          ref.watch(summaryProvider),
          onRetry: () => refreshData(ref),
          builder: (summary) => _Day(summary, onSelect: select),
        ),
      ],
    );
  }
}

class _Day extends ConsumerWidget {
  final Summary summary;
  final ValueChanged<DateTime> onSelect;

  const _Day(this.summary, {required this.onSelect});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final family = ref.watch(bookProvider) == Book.family;
    final me = ref.watch(sessionProvider.select((s) => s.user?.id));
    final categories = ref.watch(categoriesProvider).valueOrNull ?? [];
    final spent = {for (final c in summary.categories) c.categoryId: c.spent};
    // Categories with spending, plus those with a limit that is still untouched.
    final rows = categories
        .where((c) =>
            !c.isIncome && (c.monthlyLimit > 0 || spent.containsKey(c.id)))
        .toList()
      ..sort((a, b) => (spent[b.id] ?? 0).compareTo(spent[a.id] ?? 0));
    final isToday = summary.date == dateOnly(DateTime.now());
    final when = isToday ? 'hari ini' : shortDate(summary.date);
    final daysLeft = _daysInMonth(summary.date) - summary.date.day + 1;
    final perDay = (summary.monthLeft ?? 0) / daysLeft;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Reveal(child: _Balance(summary, isToday: isToday)),
        Reveal(
          order: 1,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: Row(
              children: [
                Expanded(
                  child: StatTile('Masuk $when', summary.dayIncome,
                      icon: PhosphorIconsRegular.arrowDownLeft,
                      color: colors.incomeTile),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StatTile('Keluar $when', summary.daySpent,
                      icon: PhosphorIconsRegular.arrowUpRight,
                      color: colors.expenseTile),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: isToday && perDay > 0
                      ? StatTile('Jatah per hari', perDay,
                          icon: PhosphorIconsDuotone.sun,
                          color: colors.primary,
                          ink: colors.onPrimary)
                      : StatTile('Bulan ini', summary.monthSpent,
                          icon: PhosphorIconsDuotone.calendarDots,
                          color: colors.primary,
                          ink: colors.onPrimary),
                ),
              ],
            ),
          ),
        ),
        Reveal(order: 2, child: _MonthBars(summary, onSelect: onSelect)),
        if (isToday) const BillsSection(),
        SectionTitle('Transaksi $when'),
        Reveal(
          order: 3,
          child: Morph(
            id: summary.date,
            child: summary.transactions.isEmpty
                ? const EmptyState('Belum ada transaksi pada tanggal ini.')
                : Panel(
                    child: Column(
                      children: [
                        for (final t in summary.transactions)
                          TransactionTile(
                            t,
                            showAuthor: family && t.memberId != me,
                            onTap: () =>
                                openSheet<void>(context, TransactionDetail(t)),
                          ),
                      ],
                    ),
                  ),
          ),
        ),
        if (rows.isNotEmpty) ...[
          SectionTitle('Per kategori, ${monthName(summary.date)}'),
          Panel(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              children: [
                for (final c in rows) _CategoryRow(c, spent[c.id] ?? 0),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// What is left, over the card that sets spending against the passing month.
class _Balance extends ConsumerWidget {
  final Summary summary;
  final bool isToday;

  const _Balance(this.summary, {required this.isToday});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final budget = summary.budget;

    void edit() => openSheet<void>(
        context, BudgetSheet(month: summary.date, current: budget));

    if (budget == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
        child: Aura(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Belum ada anggaran untuk ${monthName(summary.date)}.',
                  style: const TextStyle(
                      fontSize: 18,
                      height: 1.25,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.6)),
              const SizedBox(height: 8),
              Text('Terpakai bulan ini ${rupiah(summary.monthSpent)}'),
              const SizedBox(height: 16),
              FilledButton(
                  onPressed: edit,
                  style: FilledButton.styleFrom(
                      backgroundColor: colors.auraInk,
                      foregroundColor: Colors.white),
                  child: const Text('Isi anggaran')),
            ],
          ),
        ),
      );
    }

    final left = summary.leftAtDate!;
    final over = left < 0;
    final level = BudgetLevel.of(summary.spentToDate, budget);
    final used = budget <= 0 ? 1.0 : summary.spentToDate / budget;
    final days = _daysInMonth(summary.date);
    final String pace;
    if (over) {
      pace = 'Anggaran bulan ini sudah terlewati';
    } else if (summary.monthSpent != summary.spentToDate) {
      pace = 'Sisa akhir bulan ${rupiah(summary.monthLeft!)}';
    } else {
      pace = used <= summary.date.day / days
          ? 'Lebih hemat dari laju bulan ini'
          : 'Lebih cepat dari laju bulan ini';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                  '${over ? 'Melebihi anggaran' : 'Sisa anggaran'} per ${isToday ? 'hari ini' : shortDate(summary.date)}',
                  style: TextStyle(color: colors.onSurfaceVariant)),
              Money(left.abs(),
                  size: 38, color: over ? colors.error : colors.onSurface),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Aura(
            level: level,
            padding: const EdgeInsets.fromLTRB(20, 16, 16, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(monthName(summary.date),
                            style:
                                const TextStyle(fontWeight: FontWeight.w600)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Morph(id: level, child: _LevelTag(level)),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: edit,
                      tooltip: 'Ubah anggaran',
                      style: IconButton.styleFrom(
                          backgroundColor: const Color(0x73FFFFFF),
                          foregroundColor: colors.auraInk),
                      icon: const Icon(PhosphorIconsRegular.pencilSimple,
                          size: 18),
                    ),
                  ],
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(percent(used),
                        style: const TextStyle(
                            fontSize: 34,
                            height: 1.1,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -2)),
                    const SizedBox(width: 8),
                    const Expanded(
                        child: Text('terpakai',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontWeight: FontWeight.w600))),
                  ],
                ),
                const SizedBox(height: 14),
                _DayTicks(used: used, days: days, day: summary.date.day),
                const SizedBox(height: 12),
                Text(pace, style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text('${rupiah(summary.spentToDate)} dari ${rupiah(budget)}'),
                if (summary.carriedFrom != null) ...[
                  const SizedBox(height: 2),
                  Text(
                      'Sama seperti anggaran ${monthName(summary.carriedFrom!)}'),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Names the level, so it does not depend on telling the gradients apart.
class _LevelTag extends StatelessWidget {
  final BudgetLevel level;

  const _LevelTag(this.level);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 7, 12, 7),
      decoration: const ShapeDecoration(
          shape: StadiumBorder(), color: Color(0x73FFFFFF)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(level.icon,
              size: 15, color: Theme.of(context).colorScheme.auraInk),
          const SizedBox(width: 5),
          Text(level.label,
              style:
                  const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

/// One tick per day of the month. Filled ticks are budget used and the pin marks the day,
/// so ticks reaching past the pin mean money is going faster than the month.
class _DayTicks extends StatelessWidget {
  final double used;
  final int days, day;

  const _DayTicks({required this.used, required this.days, required this.day});

  @override
  Widget build(BuildContext context) {
    final ink = Theme.of(context).colorScheme.auraInk;
    final filled = used <= 0
        ? 0
        : math.max(1, (used * days).round()).clamp(0, days).toInt();
    return Semantics(
      label: '${percent(used)} anggaran terpakai pada hari ke-$day dari $days',
      child: ExcludeSemantics(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: filled.toDouble()),
          duration: motion(context, 900),
          curve: glide,
          builder: (_, value, __) => Row(
            children: [
              for (var i = 0; i < days; i++)
                Expanded(
                  child: Column(
                    children: [
                      Container(
                        height: 30,
                        margin: const EdgeInsets.symmetric(horizontal: 1.5),
                        decoration: BoxDecoration(
                          color: i < value ? ink : ink.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i + 1 == day ? ink : Colors.transparent),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Spending for each day of the month. Tapping a day opens it.
class _MonthBars extends ConsumerWidget {
  static const _height = 84.0;
  final Summary summary;
  final ValueChanged<DateTime> onSelect;

  const _MonthBars(this.summary, {required this.onSelect});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final date = summary.date;
    final days = _daysInMonth(date);
    final list = ref
            .watch(rangeTransactionsProvider((
              from: DateTime(date.year, date.month),
              to: DateTime(date.year, date.month, days)
            )))
            .valueOrNull ??
        const <Txn>[];
    final totals = List.filled(days, 0.0);
    for (final t in list) {
      if (!t.isIncome &&
          t.date.year == date.year &&
          t.date.month == date.month) {
        totals[t.date.day - 1] += t.amount;
      }
    }
    final peak = totals.fold(1.0, math.max);
    final small = TextStyle(fontSize: 12, color: colors.onSurfaceVariant);

    return Panel(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Flexible(
                child: Text('Pengeluaran harian',
                    overflow: TextOverflow.ellipsis,
                    style:
                        TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
              ),
              Flexible(
                child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('Tertinggi ${rupiah(totals.reduce(math.max))}',
                        style: small)),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: _height,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < days; i++)
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: i + 1 == date.day,
                      label:
                          '${shortDate(DateTime(date.year, date.month, i + 1))}, keluar ${rupiah(totals[i])}',
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () =>
                            onSelect(DateTime(date.year, date.month, i + 1)),
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: AnimatedContainer(
                            duration: motion(context, 460),
                            curve: glide,
                            margin: const EdgeInsets.symmetric(horizontal: 1.5),
                            height: math.max(6, _height * totals[i] / peak),
                            decoration: BoxDecoration(
                              color: i + 1 == date.day
                                  ? colors.expense
                                  : totals[i] > 0
                                      ? colors.outline
                                      : colors.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('1', style: small),
              Text('$days', style: small),
            ],
          ),
        ],
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  final Category category;
  final double spent;

  const _CategoryRow(this.category, this.spent);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final limit = category.monthlyLimit;
    final over = limit > 0 && spent > limit;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      child: Row(
        children: [
          CategoryRing(category.icon,
              value: limit > 0 ? spent / limit : null, over: over),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(category.name,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(
                  limit > 0
                      ? '${rupiah(spent)} dari ${rupiah(limit)}'
                      : rupiah(spent),
                  style: TextStyle(
                      fontSize: 13,
                      fontFeatures: tabular,
                      color: over ? colors.error : colors.onSurfaceVariant),
                ),
              ],
            ),
          ),
          if (limit > 0)
            Text(percent(spent / limit),
                style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                    fontFeatures: tabular,
                    color: over ? colors.error : colors.onSurface)),
        ],
      ),
    );
  }
}
