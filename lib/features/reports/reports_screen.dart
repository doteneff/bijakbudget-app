import 'dart:math' as math;

import 'package:flutter/foundation.dart'
    show TargetPlatform, Uint8List, defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/format.dart';
import '../../core/providers/data_providers.dart';
import '../../core/providers/session_provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/tab_page.dart';
import '../../core/widgets/ui.dart';
import 'report.dart';
import 'report_export.dart';

final reportPeriodProvider =
    StateProvider<ReportPeriod>((ref) => ReportPeriod.month(DateTime.now()));

final reportProvider = FutureProvider.autoDispose<Report>((ref) async {
  final period = ref.watch(reportPeriodProvider);
  final all = await ref.watch(
      rangeTransactionsProvider((from: period.shift(-1).from, to: period.to))
          .future);
  return Report.of(period, all, DateTime.now());
});

/// Income against spending for a month, a year or any range of dates.
class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final period = ref.watch(reportPeriodProvider);
    final value = ref.watch(reportProvider);

    void select(ReportPeriod p) =>
        ref.read(reportPeriodProvider.notifier).state = p;

    Future<void> pickRange() async {
      final picked = await showDateRangePicker(
        context: context,
        initialDateRange: DateTimeRange(start: period.from, end: period.to),
        firstDate: DateTime(2000),
        lastDate: DateTime(2100),
        helpText: 'Pilih rentang laporan',
      );
      if (picked != null) {
        select(ReportPeriod.custom(picked.start, picked.end));
      }
    }

    void changeKind(PeriodKind kind) {
      // Stay near what is on screen, but prefer today over January 1st.
      final now = DateTime.now();
      final anchor = period.contains(now) ? now : period.from;
      switch (kind) {
        case PeriodKind.month:
          select(ReportPeriod.month(anchor));
        case PeriodKind.year:
          select(ReportPeriod.year(anchor.year));
        case PeriodKind.custom:
          pickRange();
      }
    }

    return TabPage(
      title: 'Laporan',
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
          child: PillSwitch<PeriodKind>(
            options: const [
              (PeriodKind.month, 'Bulan'),
              (PeriodKind.year, 'Tahun'),
              (PeriodKind.custom, 'Rentang'),
            ],
            selected: period.kind,
            onChanged: changeKind,
          ),
        ),
        ArrowPicker(
          label: period.label,
          previousTooltip: 'Periode sebelumnya',
          nextTooltip: 'Periode berikutnya',
          onPrevious: () => select(period.shift(-1)),
          onNext: () => select(period.shift(1)),
          onTap: period.kind == PeriodKind.custom ? pickRange : null,
          resetLabel:
              period.kind == PeriodKind.year ? 'Tahun ini' : 'Bulan ini',
          onReset: period.kind == PeriodKind.custom ||
                  period.contains(dateOnly(DateTime.now()))
              ? null
              : () => select(period.kind == PeriodKind.year
                  ? ReportPeriod.year(DateTime.now().year)
                  : ReportPeriod.month(DateTime.now())),
        ),
        AsyncView(
          value,
          onRetry: () => refreshData(ref),
          builder: (r) => r.transactions.isEmpty
              ? EmptyState('Belum ada transaksi di ${r.period.label}.')
              : _ReportBody(r),
        ),
      ],
    );
  }
}

class _ReportBody extends StatelessWidget {
  final Report report;

  const _ReportBody(this.report);

  @override
  Widget build(BuildContext context) {
    final r = report;
    final colors = Theme.of(context).colorScheme;
    final change = r.expenseChange;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Reveal(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: InkCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(r.net < 0
                      ? 'Selisih, lebih banyak keluar'
                      : 'Selisih, lebih banyak masuk'),
                  Money(r.net.abs(), size: 34, color: Colors.white),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: () => openSheet<void>(context, _ExportSheet(r)),
                    style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: colors.auraInk,
                        minimumSize: const Size(48, 46),
                        padding: const EdgeInsets.symmetric(horizontal: 18)),
                    icon: const Icon(PhosphorIconsRegular.export, size: 18),
                    label: const Text('Ekspor'),
                  ),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
          child: Row(
            children: [
              Expanded(
                  child: StatTile('Pemasukan', r.income,
                      icon: PhosphorIconsRegular.arrowDownLeft,
                      color: colors.incomeTile)),
              const SizedBox(width: 10),
              Expanded(
                  child: StatTile('Pengeluaran', r.expense,
                      icon: PhosphorIconsRegular.arrowUpRight,
                      color: colors.expenseTile)),
            ],
          ),
        ),
        Panel(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (change != null) ...[
                Text(
                  change.abs() < 0.005
                      ? 'Pengeluaran tetap'
                      : 'Pengeluaran ${change > 0 ? 'naik' : 'turun'} ${percent(change.abs())}',
                  style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4),
                ),
                Text('dibanding ${r.comparedTo}',
                    style: TextStyle(
                        fontSize: 13, color: colors.onSurfaceVariant)),
                const SizedBox(height: 14),
              ],
              _Bars(r.buckets),
              const SizedBox(height: 14),
              Wrap(spacing: 16, runSpacing: 4, children: [
                _Legend('Pemasukan', colors.income),
                _Legend('Pengeluaran', colors.expense),
              ]),
            ],
          ),
        ),
        if (r.expenses.isNotEmpty) ...[
          const SectionTitle('Pengeluaran per kategori'),
          _Categories(r.expenses, r.expense),
        ],
        if (r.incomes.isNotEmpty) ...[
          const SectionTitle('Pemasukan per kategori'),
          _Categories(r.incomes, r.income),
        ],
        const SectionTitle('Angka per periode'),
        Panel(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: _Numbers(r.buckets),
        ),
      ],
    );
  }
}

/// Paired bars. Tapping or hovering a pair shows its exact amounts.
class _Bars extends StatefulWidget {
  final List<Bucket> buckets;

  const _Bars(this.buckets);

  @override
  State<_Bars> createState() => _BarsState();
}

class _BarsState extends State<_Bars> {
  static const _height = 150.0;
  int? _selected;

  @override
  void didUpdateWidget(_Bars old) {
    super.didUpdateWidget(old);
    if (old.buckets != widget.buckets) _selected = null;
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final buckets = widget.buckets;
    final small = TextStyle(
        fontSize: 11, color: colors.onSurfaceVariant, fontFeatures: tabular);
    final peak =
        buckets.fold(1.0, (m, b) => math.max(m, math.max(b.income, b.expense)));
    final every = (buckets.length / 12).ceil();
    final picked = _selected == null ? null : buckets[_selected!];

    Widget bar(double value, Color color) => Flexible(
          child: AnimatedContainer(
            duration: motion(context, 520),
            curve: glide,
            constraints: const BoxConstraints(maxWidth: 18),
            height: value == 0 ? 0 : math.max(3, _height * value / peak),
            margin: const EdgeInsets.symmetric(horizontal: 1),
            decoration: BoxDecoration(
                color: color, borderRadius: BorderRadius.circular(7)),
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 36),
          child: Text(
            picked == null
                ? 'Ketuk batang untuk melihat angkanya. Garis atas ${rupiah(peak)}.'
                : '${dateRange(picked.from, picked.to)}\nMasuk ${rupiah(picked.income)}, keluar ${rupiah(picked.expense)}',
            style: small.copyWith(
                fontSize: 13, color: picked == null ? null : colors.onSurface),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
              border: Border.symmetric(
                  horizontal: BorderSide(color: colors.outlineVariant))),
          height: _height + 2,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, b) in buckets.indexed)
                Expanded(
                  child: Semantics(
                    button: true,
                    label:
                        '${dateRange(b.from, b.to)}, masuk ${rupiah(b.income)}, keluar ${rupiah(b.expense)}',
                    child: InkWell(
                      onTap: () => setState(() => _selected = i),
                      onHover: (on) {
                        if (on) setState(() => _selected = i);
                      },
                      child: ColoredBox(
                        color: _selected == i
                            ? colors.surfaceContainerHighest
                            : Colors.transparent,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            bar(b.income, colors.income),
                            bar(b.expense, colors.expense),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        ExcludeSemantics(
          child: Row(
            children: [
              for (final (i, b) in buckets.indexed)
                Expanded(
                  child: i % every == 0
                      ? FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(b.label, style: small))
                      : const SizedBox.shrink(),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  final String label;
  final Color color;

  const _Legend(this.label, this.color);

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Flexible(
            child: Text(label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 13,
                    color: Theme.of(context).colorScheme.onSurfaceVariant)),
          ),
        ],
      );
}

class _Categories extends StatelessWidget {
  final List<CategoryTotal> items;
  final double total;

  const _Categories(this.items, this.total);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Panel(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 10),
      child: Column(
        children: [
          SplitBar(
              [for (final c in items) (c.amount, colors.category(c.icon))]),
          const SizedBox(height: 10),
          for (final c in items)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  CategoryBadge(c.icon),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(c.name,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 2),
                        Text(rupiah(c.amount),
                            style: TextStyle(
                                fontSize: 13,
                                fontFeatures: tabular,
                                color: colors.onSurfaceVariant)),
                      ],
                    ),
                  ),
                  Text(percent(total == 0 ? 0 : c.amount / total),
                      style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.4,
                          fontFeatures: tabular)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Numbers extends StatelessWidget {
  final List<Bucket> buckets;

  const _Numbers(this.buckets);

  @override
  Widget build(BuildContext context) {
    final muted = TextStyle(
        fontSize: 13, color: Theme.of(context).colorScheme.onSurfaceVariant);
    const number = TextStyle(fontSize: 13, fontFeatures: tabular);
    Widget cell(String text, TextStyle style, {bool end = true}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: end ? Alignment.centerRight : Alignment.centerLeft,
            child: Text(text, style: style),
          ),
        );
    return Table(
      columnWidths: const {
        0: FlexColumnWidth(2),
        1: FlexColumnWidth(3),
        2: FlexColumnWidth(3)
      },
      children: [
        TableRow(children: [
          cell('Periode', muted, end: false),
          cell('Pemasukan', muted),
          cell('Pengeluaran', muted),
        ]),
        for (final b in buckets)
          TableRow(children: [
            cell(b.label, number, end: false),
            cell(rupiah(b.income), number),
            cell(rupiah(b.expense), number),
          ]),
      ],
    );
  }
}

class _ExportSheet extends ConsumerWidget {
  final Report report;

  const _ExportSheet(this.report);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(sessionProvider.select((s) => s.user));
    final family = ref.watch(bookProvider) == Book.family;

    Future<void> export(String extension, String mimeType,
        Future<List<int>> Function() create) async {
      final box = context.findRenderObject() as RenderBox?;
      final origin =
          box == null ? null : box.localToGlobal(Offset.zero) & box.size;
      final messenger = ScaffoldMessenger.of(context);
      final navigator = Navigator.of(context);
      final ok = await attempt(context, () async {
        final bytes = await create();
        await ref.read(saveFileProvider)(Uint8List.fromList(bytes),
            reportFileName(report, extension), mimeType, origin);
      });
      if (!ok) return;
      if (navigator.mounted) navigator.pop();
      if (kIsWeb && defaultTargetPlatform != TargetPlatform.iOS) {
        messenger
            .showSnackBar(const SnackBar(content: Text('Laporan diunduh.')));
      }
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Ekspor ${report.period.label}',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        const Text(
            'PDF berisi ringkasan, grafik, kategori, dan semua transaksi. CSV berisi daftar transaksi untuk Excel atau Google Sheets.'),
        const SizedBox(height: 16),
        BusyButton(
          'Ekspor PDF',
          icon: const Icon(PhosphorIconsRegular.filePdf, size: 18),
          onPressed: () => export(
              'pdf',
              'application/pdf',
              () => reportPdf(report,
                  book: family
                      ? 'Buku keluarga'
                      : 'Buku pribadi ${user?.name ?? ''}',
                  createdAt: DateTime.now())),
        ),
        const SizedBox(height: 10),
        BusyButton(
          'Ekspor CSV',
          outlined: true,
          icon: const Icon(PhosphorIconsRegular.fileCsv, size: 18),
          onPressed: () =>
              export('csv', 'text/csv', () async => reportCsv(report)),
        ),
      ],
    );
  }
}
