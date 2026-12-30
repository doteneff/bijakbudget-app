import 'dart:convert';
import 'dart:io';

import 'package:bijak_budget/core/models/models.dart';
import 'package:bijak_budget/features/reports/report.dart';
import 'package:bijak_budget/features/reports/report_export.dart';
import 'package:bijak_budget/core/widgets/ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'fake_app.dart';

Txn entry(String date, num amount,
        {bool income = false, String title = 'Catatan', String? note}) =>
    Txn.fromJson({
      ...txn('t', title, amount, categories[income ? 2 : 0], date: date),
      'type': income ? 'income' : 'expense',
      'note': note,
      'member': {'name': 'Rani Wijaya'},
    });

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  test('a month is totalled by week and category, without its neighbours', () {
    final r = Report.of(
        ReportPeriod.month(DateTime(2026, 12)),
        [
          entry('2026-12-01', 9000000, income: true),
          entry('2026-12-07', 100000),
          entry('2026-12-08', 50000),
          entry('2026-12-31', 25000),
          entry('2026-11-30', 700000),
        ],
        DateTime(2027, 2, 1));
    expect(r.income, 9000000);
    expect(r.expense, 175000);
    expect(r.net, 8825000);
    expect(r.buckets.map((b) => b.label),
        ['1–7', '8–14', '15–21', '22–28', '29–31']);
    expect(r.buckets.map((b) => b.expense), [100000, 50000, 0, 0, 25000]);
    expect(r.expenses.single.amount, 175000);
    expect(r.expenseChange, closeTo(-0.75, 0.001));
  });

  test('a period in progress is compared up to the same day', () {
    final r = Report.of(
        ReportPeriod.month(DateTime(2026, 12)),
        [
          entry('2026-12-05', 200000),
          entry('2026-11-05', 100000),
          entry('2026-11-25', 900000),
        ],
        DateTime(2026, 12, 10));
    expect(r.expenseChange, 1);
    expect(r.comparedTo, contains('10 Nov'));
  });

  test('every kind of period covers its dates exactly once', () {
    for (final p in [
      ReportPeriod.month(DateTime(2028, 2)),
      ReportPeriod.year(2028),
      ReportPeriod.custom(DateTime(2026, 11, 20), DateTime(2026, 12, 9)),
      ReportPeriod.custom(DateTime(2025, 3, 14), DateTime(2026, 12, 9)),
      ReportPeriod.custom(DateTime(2020, 3, 14), DateTime(2026, 12, 9)),
    ]) {
      final buckets = Report.of(p, [], DateTime(2026)).buckets;
      expect(buckets.first.from, p.from);
      expect(buckets.last.to, p.to);
      for (var i = 1; i < buckets.length; i++) {
        final previous = buckets[i - 1].to;
        expect(buckets[i].from,
            DateTime(previous.year, previous.month, previous.day + 1));
      }
    }
    expect(
        ReportPeriod.month(DateTime(2026, 1)).shift(-1).label, 'Desember 2025');
  });

  test('csv quotes text and defuses formulas', () {
    final r = Report.of(
        ReportPeriod.month(DateTime(2026, 12)),
        [
          entry('2026-12-02', 5000, title: '=1+1', note: 'a;"b"'),
        ],
        DateTime(2026, 12, 10));
    final lines = utf8.decode(reportCsv(r)).split('\r\n');
    expect(lines[1],
        '2026-12-02;Pengeluaran;"\'=1+1";"Makan & minum";"Rani Wijaya";"a;""b""";5000');
  });

  test('a long pdf with unsupported characters is still created', () async {
    final r = Report.of(
        ReportPeriod.year(2026),
        [
          for (var i = 0; i < 1200; i++)
            entry(
                '2026-${(i % 12 + 1).toString().padLeft(2, '0')}-${(i % 28 + 1).toString().padLeft(2, '0')}',
                10000 + i * 100,
                income: i % 9 == 0,
                title: i == 0 ? 'Kopi ☕ – “enak”' : 'Belanja $i'),
        ],
        DateTime(2027));
    final bytes = await reportPdf(r,
        book: 'Buku keluarga', createdAt: DateTime(2026, 12, 30));
    expect(ascii.decode(bytes.take(5).toList()), '%PDF-');
    final out = Platform.environment['REPORT_PDF'];
    if (out != null) File(out).writeAsBytesSync(bytes);
  });

  testWidgets('choosing a year requests it and the pdf can be exported',
      (tester) async {
    final year = DateTime.now().year;
    final server = FakeServer()
      ..overrides['GET /transactions'] = (
        200,
        [txn('t1', 'Nasi padang', 32000, categories[0], date: '$year-01-02')]
      );
    final saved = <(String, List<int>)>[];
    await pumpApp(tester,
        server: server,
        store: MemoryStore({'session_token': 'token'}),
        overrides: [
          saveFileProvider.overrideWithValue(
              (bytes, name, _, __) async => saved.add((name, bytes)))
        ]);
    await tester.tap(find.byTooltip('Laporan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tahun'));
    await tester.pumpAndSettle();
    final query = server.requests
        .lastWhere((r) => r.path.endsWith('/transactions'))
        .queryParameters;
    expect(query['from'], '${year - 1}-01-01');
    expect(query['to'], '$year-12-31');
    expect(find.text('Pengeluaran per kategori'), findsOneWidget);

    await centre(tester, find.bySemanticsLabel(RegExp('^1 Jan')));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel(RegExp('^1 Jan')));
    await tester.pumpAndSettle();
    expect(find.textContaining('keluar Rp 32.000'), findsOneWidget);

    await centre(tester, find.text('Ekspor'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ekspor'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Ekspor PDF'));
    await tester.pumpAndSettle();
    expect(saved.single.$1, 'bijakbudget_$year-01-01_$year-12-31.pdf');
    expect(find.text('Ekspor PDF'), findsNothing);
  });

  testWidgets('signing in and registering fit a small phone with large text',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(tester, server: FakeServer(), store: MemoryStore());
    expect(tester.takeException(), isNull);
    final register = find.text('Belum punya akun? Daftar');
    await centre(tester, register);
    await tester.pumpAndSettle();
    await tester.tap(register);
    await tester.pumpAndSettle();
    expect(find.text('Mulai bijak hari ini.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('screens fit a small phone with large text', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    // The test font is about twice as wide as Roboto, so this stands in for large text.
    addTearDown(tester.view.reset);
    await pumpApp(tester,
        server: FakeServer(), store: MemoryStore({'session_token': 'token'}));
    for (final icon in [
      PhosphorIconsRegular.receipt,
      PhosphorIconsRegular.chartBar,
      PhosphorIconsRegular.wallet,
      PhosphorIconsRegular.user
    ]) {
      await tester.tap(find.byIcon(icon).last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: "$icon");
    }
  });
}
