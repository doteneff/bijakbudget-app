import 'dart:convert';
import 'dart:ui' show Rect;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import '../../core/format.dart';
import '../../core/models/models.dart';
import 'report.dart';

typedef SaveFile = Future<void> Function(
    Uint8List bytes, String name, String mimeType, Rect? origin);

/// Opens the share sheet, which also offers saving. Computer browsers download.
final saveFileProvider =
    Provider<SaveFile>((ref) => (bytes, name, mimeType, origin) async {
          final file = XFile.fromData(bytes, name: name, mimeType: mimeType);
          // iPhone web apps have no download list, so they share like phones do.
          if (kIsWeb && defaultTargetPlatform != TargetPlatform.iOS) {
            await file.saveTo(name);
          } else {
            await SharePlus.instance.share(ShareParams(
                files: [file],
                fileNameOverrides: [name],
                sharePositionOrigin: origin));
          }
        });

String reportFileName(Report r, String extension) =>
    'bijakbudget_${apiDate(r.period.from)}_${apiDate(r.period.to)}.$extension';

/// Semicolons because spreadsheets set to Indonesian use the comma for decimals.
Uint8List reportCsv(Report r) {
  String cell(String? value) {
    var v = value ?? '';
    // Text a spreadsheet would otherwise run as a formula.
    if (RegExp(r'^[=+\-@\t\r]').hasMatch(v)) v = "'$v";
    return '"${v.replaceAll('"', '""')}"';
  }

  final rows = [
    'Tanggal;Jenis;Judul;Kategori;Dicatat oleh;Catatan;Jumlah',
    for (final t in r.transactions)
      [
        apiDate(t.date),
        t.isIncome ? 'Pemasukan' : 'Pengeluaran',
        cell(t.title),
        cell(t.category?.name),
        cell(t.memberName),
        cell(t.note),
        t.amount.round(),
      ].join(';'),
  ];
  // The byte order mark makes Excel read the file as UTF-8.
  return Uint8List.fromList(utf8.encode('\uFEFF${rows.join('\r\n')}\r\n'));
}

/// The built-in PDF font only covers Latin-1, so other characters are dropped.
String _latin(String s) => s
    .replaceAll('−', '-')
    .replaceAll(RegExp('[–—]'), '-')
    .replaceAll(RegExp('[‘’]'), "'")
    .replaceAll(RegExp('[“”]'), '"')
    .replaceAll('…', '...')
    .replaceAll(RegExp(r'[^\x20-\x7E\u00A0-\u00FF]'), ' ')
    .trim();

Future<Uint8List> reportPdf(Report r,
    {required String book, required DateTime createdAt}) {
  const blue = PdfColor.fromInt(0xFF4A6CF0);
  const ink = PdfColor.fromInt(0xFF17121F);
  const pink = PdfColor.fromInt(0xFFE0529C);
  const muted = PdfColor.fromInt(0xFF63616C);
  const line = PdfColor.fromInt(0xFFDDDCE3);

  final doc = pw.Document(
      title: _latin('Laporan ${r.period.label}'), author: 'BijakBudget');
  final bold = pw.TextStyle(fontWeight: pw.FontWeight.bold);

  pw.Widget heading(String text) => pw.Padding(
        padding: const pw.EdgeInsets.only(top: 22, bottom: 8),
        child: pw.Text(text, style: bold.copyWith(fontSize: 14)),
      );

  pw.Widget figure(String label, String value) => pw.Expanded(
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(label, style: const pw.TextStyle(color: muted)),
            pw.SizedBox(height: 3),
            pw.Text(_latin(value), style: bold.copyWith(fontSize: 16)),
          ],
        ),
      );

  pw.Widget table(
          List<String> headers, List<List<String>> rows, List<double> flex) =>
      pw.TableHelper.fromTextArray(
        headers: headers,
        data: [
          for (final row in rows) [for (final c in row) _latin(c)]
        ],
        border: const pw.TableBorder(
            horizontalInside: pw.BorderSide(color: line, width: 0.6)),
        headerStyle: bold.copyWith(color: muted, fontSize: 9),
        cellStyle: const pw.TextStyle(fontSize: 9),
        cellPadding: const pw.EdgeInsets.symmetric(vertical: 5, horizontal: 4),
        columnWidths: {
          for (final (i, f) in flex.indexed) i: pw.FlexColumnWidth(f)
        },
        cellAlignments: {
          for (var i = 0; i < headers.length; i++)
            i: headers[i] == 'Tanggal' ||
                    headers[i] == 'Judul' ||
                    headers[i] == 'Kategori' ||
                    headers[i] == 'Dicatat oleh' ||
                    headers[i] == 'Periode'
                ? pw.Alignment.centerLeft
                : pw.Alignment.centerRight
        },
      );

  pw.Widget legend(PdfColor color, String text) => pw.Row(children: [
        pw.Container(width: 8, height: 8, color: color),
        pw.SizedBox(width: 5),
        pw.Text(text, style: const pw.TextStyle(fontSize: 9)),
        pw.SizedBox(width: 14),
      ]);

  final peak = r.buckets.fold(
      1.0, (m, b) => [m, b.income, b.expense].reduce((a, c) => a > c ? a : c));
  pw.Widget bar(double value, PdfColor color) => pw.Expanded(
        child: pw.Container(
          height: 110 * value / peak,
          margin: const pw.EdgeInsets.symmetric(horizontal: 1),
          color: color,
        ),
      );

  pw.Widget share(List<CategoryTotal> list, double total) => table(
        ['Kategori', 'Jumlah', 'Porsi'],
        [
          for (final c in list)
            [
              c.name,
              rupiah(c.amount),
              total == 0 ? '0%' : percent(c.amount / total)
            ]
        ],
        [3, 2, 1],
      );

  final authors = r.transactions.any((t) => t.memberName != null);
  List<String> txnRow(Txn t) => [
        apiDate(t.date),
        t.title,
        t.category?.name ?? 'Tanpa kategori',
        if (authors) t.memberName ?? '',
        '${t.isIncome ? '+' : '-'}${rupiah(t.amount)}',
      ];

  doc.addPage(pw.MultiPage(
    maxPages: 2000,
    pageTheme: const pw.PageTheme(
        pageFormat: PdfPageFormat.a4, margin: pw.EdgeInsets.all(36)),
    footer: (c) => pw.Padding(
      padding: const pw.EdgeInsets.only(top: 12),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(_latin('Dibuat ${longDate(createdAt)}'),
              style: const pw.TextStyle(fontSize: 8, color: muted)),
          pw.Text('Halaman ${c.pageNumber} dari ${c.pagesCount}',
              style: const pw.TextStyle(fontSize: 8, color: muted)),
        ],
      ),
    ),
    build: (_) => [
      pw.Container(
        width: double.infinity,
        padding: const pw.EdgeInsets.all(20),
        decoration: const pw.BoxDecoration(
            gradient: pw.LinearGradient(colors: [
              PdfColor.fromInt(0xFFC3B5FA),
              PdfColor.fromInt(0xFFF3B6DB),
              PdfColor.fromInt(0xFFFFD1A3),
            ]),
            borderRadius: pw.BorderRadius.all(pw.Radius.circular(14))),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text('BijakBudget', style: const pw.TextStyle(color: ink)),
            pw.SizedBox(height: 14),
            pw.Text(_latin('Laporan ${r.period.label}'),
                style: bold.copyWith(color: ink, fontSize: 24)),
            pw.SizedBox(height: 4),
            pw.Text(_latin(book), style: const pw.TextStyle(color: ink)),
          ],
        ),
      ),
      pw.SizedBox(height: 18),
      pw.Row(children: [
        figure('Pemasukan', rupiah(r.income)),
        figure('Pengeluaran', rupiah(r.expense)),
        figure('Selisih', rupiah(r.net)),
      ]),
      heading('Pemasukan dan pengeluaran'),
      pw.Row(children: [
        legend(blue, 'Pemasukan'),
        legend(pink, 'Pengeluaran'),
      ]),
      pw.SizedBox(height: 10),
      pw.Container(
        height: 112,
        decoration: const pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: line))),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            for (final b in r.buckets)
              pw.Expanded(
                child: pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(horizontal: 4),
                  child: pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [bar(b.income, blue), bar(b.expense, pink)],
                  ),
                ),
              ),
          ],
        ),
      ),
      pw.SizedBox(height: 4),
      pw.Row(children: [
        for (final b in r.buckets)
          pw.Expanded(
              child: pw.Text(_latin(b.label),
                  textAlign: pw.TextAlign.center,
                  style: const pw.TextStyle(fontSize: 7, color: muted))),
      ]),
      pw.SizedBox(height: 12),
      table(
        ['Periode', 'Pemasukan', 'Pengeluaran', 'Selisih'],
        [
          for (final b in r.buckets)
            [
              b.label,
              rupiah(b.income),
              rupiah(b.expense),
              rupiah(b.income - b.expense)
            ]
        ],
        [2, 2, 2, 2],
      ),
      if (r.expenses.isNotEmpty) ...[
        heading('Pengeluaran per kategori'),
        share(r.expenses, r.expense),
      ],
      if (r.incomes.isNotEmpty) ...[
        heading('Pemasukan per kategori'),
        share(r.incomes, r.income),
      ],
      heading('Semua transaksi (${r.transactions.length})'),
      table(
        ['Tanggal', 'Judul', 'Kategori', if (authors) 'Dicatat oleh', 'Jumlah'],
        r.transactions.map(txnRow).toList(),
        [1.5, 3, 2.2, if (authors) 2, 2],
      ),
    ],
  ));
  return doc.save();
}
