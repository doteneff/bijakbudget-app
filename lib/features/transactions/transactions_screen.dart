import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/format.dart';
import '../../core/models/models.dart';
import '../../core/providers/data_providers.dart';
import '../../core/providers/session_provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/tab_page.dart';
import '../../core/widgets/ui.dart';
import 'transaction_detail.dart';

/// One month of entries: a calendar shaded by spending, then the days themselves.
class TransactionsScreen extends ConsumerWidget {
  const TransactionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = ref.watch(selectedMonthProvider);

    void shift(int by) => ref.read(selectedMonthProvider.notifier).state =
        DateTime(month.year, month.month + by);

    final now = DateTime.now();
    final current = month.year == now.year && month.month == now.month;

    return TabPage(
      title: 'Transaksi',
      pinned: ArrowPicker(
        label: monthName(month),
        previousTooltip: 'Bulan sebelumnya',
        nextTooltip: 'Bulan berikutnya',
        onPrevious: () => shift(-1),
        onNext: () => shift(1),
        resetLabel: 'Bulan ini',
        onReset: current
            ? null
            : () => ref.read(selectedMonthProvider.notifier).state =
                DateTime(now.year, now.month),
      ),
      children: [
        AsyncView(
          ref.watch(monthTransactionsProvider),
          onRetry: () => refreshData(ref),
          builder: (data) => _Month(data.month, data.list),
        ),
      ],
    );
  }
}

class _Month extends ConsumerStatefulWidget {
  final DateTime month;
  final List<Txn> list;

  const _Month(this.month, this.list);

  @override
  ConsumerState<_Month> createState() => _MonthState();
}

class _MonthState extends ConsumerState<_Month> {
  /// Limits the list to one day. Null shows the whole month.
  DateTime? _day;

  @override
  void didUpdateWidget(_Month old) {
    super.didUpdateWidget(old);
    if (old.month != widget.month) _day = null;
  }

  @override
  Widget build(BuildContext context) {
    final family = ref.watch(bookProvider) == Book.family;
    final me = ref.watch(sessionProvider.select((s) => s.user?.id));
    double total(bool income) => widget.list
        .where((t) => t.isIncome == income)
        .fold(0.0, (sum, t) => sum + t.amount);
    final days = <DateTime, List<Txn>>{};
    for (final t in widget.list) {
      if (_day == null || t.date == _day) {
        days.putIfAbsent(t.date, () => []).add(t);
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Reveal(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: InkCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Keluar di ${monthName(widget.month)}'),
                  Money(total(false), size: 42, color: Colors.white),
                  const SizedBox(height: 16),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    _Tag(PhosphorIconsRegular.arrowDownLeft,
                        'Masuk ${rupiah(total(true))}'),
                    _Tag(PhosphorIconsRegular.receipt,
                        '${widget.list.length} transaksi'),
                  ]),
                ],
              ),
            ),
          ),
        ),
        Reveal(
          order: 1,
          child: _Calendar(
            widget.month,
            widget.list,
            selected: _day,
            onSelect: (d) => setState(() => _day = d == _day ? null : d),
          ),
        ),
        SectionTitle(
          _day == null ? 'Semua hari' : longDate(_day!),
          trailing: _day == null
              ? null
              : TextButton(
                  onPressed: () => setState(() => _day = null),
                  child: const Text('Lihat semua')),
        ),
        Reveal(
          order: 2,
          child: Morph(
            id: (widget.month, _day),
            child: days.isEmpty
                ? EmptyState(_day == null
                    ? 'Belum ada transaksi di ${monthName(widget.month)}.'
                    : 'Belum ada transaksi pada tanggal ini.')
                : Column(
                    children: [
                      for (final day in days.entries)
                        _DayGroup(
                          day.key,
                          [
                            for (final t in day.value)
                              TransactionTile(
                                t,
                                showAuthor: family && t.memberId != me,
                                onTap: () => openSheet<void>(
                                    context, TransactionDetail(t)),
                              ),
                          ],
                        ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}

class _Tag extends StatelessWidget {
  final IconData icon;
  final String text;

  const _Tag(this.icon, this.text);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: const ShapeDecoration(
            shape: StadiumBorder(), color: Color(0x2EFFFFFF)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            PhosphorIcon(icon, size: 16, color: Colors.white),
            const SizedBox(width: 6),
            Flexible(
              child: Text(text,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      fontFeatures: tabular)),
            ),
          ],
        ),
      );
}

/// The date as a stamp beside that day's entries.
class _DayGroup extends StatelessWidget {
  final DateTime date;
  final List<Widget> tiles;

  const _DayGroup(this.date, this.tiles);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(left: 10, bottom: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              label: longDate(date),
              child: ExcludeSemantics(
                child: SizedBox(
                  width: 50,
                  child: Column(
                    children: [
                      const SizedBox(height: 10),
                      FittedBox(
                        child: Text('${date.day}',
                            style: const TextStyle(
                                fontSize: 26,
                                height: 1.1,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -1)),
                      ),
                      FittedBox(
                        child: Text(DateFormat('EEE', 'id_ID').format(date),
                            style: TextStyle(
                                fontSize: 13,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: Panel(
                  margin: const EdgeInsets.only(left: 6, right: 16),
                  child: Column(children: tiles)),
            ),
          ],
        ),
      );
}

/// Each day is shaded by how much was spent. Tapping one shows only that day.
class _Calendar extends StatelessWidget {
  final DateTime month;
  final List<Txn> list;
  final DateTime? selected;
  final ValueChanged<DateTime> onSelect;

  const _Calendar(this.month, this.list,
      {required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final count = DateTime(month.year, month.month + 1, 0).day;
    final spent = List.filled(count, 0.0);
    for (final t in list) {
      if (!t.isIncome &&
          t.date.year == month.year &&
          t.date.month == month.month) {
        spent[t.date.day - 1] += t.amount;
      }
    }
    final peak = spent.fold(1.0, math.max);
    final lead = DateTime(month.year, month.month).weekday - 1;
    final weeks = ((lead + count) / 7).ceil();

    Widget cell(int day) {
      if (day < 1 || day > count) return const SizedBox.shrink();
      final date = DateTime(month.year, month.month, day);
      final value = spent[day - 1];
      final chosen = date == selected;
      // The square root keeps small days visible beside one very large day.
      final fill = chosen
          ? colors.primary
          : value == 0
              ? colors.surfaceContainerHighest.withValues(alpha: 0.55)
              : Color.lerp(
                  colors.expenseTile, colors.expense, math.sqrt(value / peak))!;
      final dark = value > 0 || chosen
          ? ThemeData.estimateBrightnessForColor(fill) == Brightness.dark
          : colors.brightness == Brightness.dark;
      return Semantics(
        button: true,
        selected: chosen,
        label: '${shortDate(date)}, keluar ${rupiah(value)}',
        child: ExcludeSemantics(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onSelect(date),
            child: AspectRatio(
              aspectRatio: 1,
              child: AnimatedContainer(
                duration: motion(context, 380),
                curve: glide,
                margin: EdgeInsets.all(chosen ? 1 : 3),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    color: fill,
                    borderRadius: BorderRadius.circular(chosen ? 16 : 24)),
                child: FittedBox(
                  child: Text('$day',
                      style: TextStyle(
                          fontSize: 13.5,
                          fontWeight:
                              value > 0 ? FontWeight.w700 : FontWeight.w500,
                          color: dark ? Colors.white : colors.auraInk)),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Panel(
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
      child: Column(
        children: [
          ExcludeSemantics(
            child: Row(
              children: [
                for (final d in const ['S', 'S', 'R', 'K', 'J', 'S', 'M'])
                  Expanded(
                    child: Text(d,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 12, color: colors.onSurfaceVariant)),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Morph(
            id: month,
            child: Column(
              children: [
                for (var w = 0; w < weeks; w++)
                  Row(
                    children: [
                      for (var d = 0; d < 7; d++)
                        Expanded(child: cell(w * 7 + d - lead + 1)),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
