import 'package:bijak_budget/core/format.dart';
import 'package:bijak_budget/core/models/models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_app.dart';

MemoryStore signedIn() => MemoryStore({'session_token': 'token'});

DateTime inDays(int days) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day + days);
}

Map<String, dynamic> bill(String id, String name, num amount, int days,
        {String frequency = 'monthly', int? left, String? assetId}) =>
    {
      'id': id,
      'name': name,
      'amount': amount,
      'categoryId': 'c1',
      'category': categories[0],
      'assetId': assetId,
      'frequency': frequency,
      'nextDue': apiDate(inDays(days)),
      'followingDue': left == 1 ? null : apiDate(inDays(days + 30)),
      'paymentsLeft': left,
    };

Future<void> tapOn(WidgetTester tester, Finder finder) async {
  await centre(tester, finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  test('what has to be paid by a date', () {
    double due(String next, String frequency, {int? left}) => Bill.fromJson({
          'id': 'b',
          'name': 'x',
          'categoryId': 'c',
          'amount': 100,
          'frequency': frequency,
          'nextDue': next,
          'paymentsLeft': left,
        }).dueBy(DateTime(2027, 1, 9));
    expect(due('2027-01-09', 'monthly'), 100);
    expect(due('2027-01-10', 'monthly'), 0);
    expect(due('2026-12-10', 'monthly'), 100);
    expect(due('2026-12-09', 'monthly'), 200);
    expect(due('2026-11-05', 'monthly'), 300); // two of them overdue
    expect(due('2026-12-12', 'weekly'), 500); // up to 9 January itself
    expect(due('2026-12-12', 'weekly', left: 2), 200);
    expect(due('2026-01-09', 'yearly'), 200);
    expect(due('2026-01-10', 'yearly'), 100);
  });

  testWidgets('a wallet is saved with an expense and suggested next time',
      (tester) async {
    final server = FakeServer()
      ..overrides['POST /transactions'] = (201, {'id': 'new'});
    await pumpApp(tester, server: server, store: signedIn());

    Future<Map<dynamic, dynamic>> record({String? wallet}) async {
      await tester.tap(find.byTooltip('Catat transaksi'));
      await tester.pumpAndSettle();
      await tester.enterText(field('Jumlah'), '45000');
      await tapOn(tester, find.text('Transportasi').last);
      expect(find.text('Reksa dana'), findsNothing); // not a wallet
      if (wallet != null) await tapOn(tester, find.text(wallet));
      await tapOn(tester, find.text('Simpan'));
      return server.requests
          .lastWhere(
              (r) => r.method == 'POST' && r.path.endsWith('/transactions'))
          .data as Map;
    }

    expect((await record())['assetId'], isNull);
    expect((await record(wallet: 'Dompet'))['assetId'], 'a3');
    expect((await record())['assetId'], 'a3');
    // Tapping the suggested wallet again means none.
    expect((await record(wallet: 'Dompet'))['assetId'], isNull);
  });

  testWidgets('renaming a wallet leaves its balance alone', (tester) async {
    final server = FakeServer();
    await pumpApp(tester, server: server, store: signedIn());
    await tester.tap(find.byTooltip('Aset'));
    await tester.pumpAndSettle();
    Future<Map<dynamic, dynamic>> change(String label, String text) async {
      await tester.tap(find.byTooltip('Ubah Tabungan BCA'));
      await tester.pumpAndSettle();
      await tester.enterText(field(label), text);
      await tapOn(tester, find.text('Simpan'));
      return server.requests.lastWhere((r) => r.method == 'PUT').data as Map;
    }

    expect(await change('Nama aset', 'BCA Utama'), isNot(contains('value')));
    expect((await change('Saldo', '500000'))['value'], 500000);
  });

  testWidgets('a carried over budget says where it is from', (tester) async {
    await pumpApp(tester,
        server: FakeServer()..budgetMonth = '2020-01', store: signedIn());
    expect(find.text('Sama seperti anggaran Januari 2020'), findsOneWidget);
  });

  testWidgets('a forgotten password is replaced with the emailed code',
      (tester) async {
    final server = FakeServer()
      ..overrides['POST /auth/password/reset'] =
          (200, {'token': 'new-token', 'user': user});
    await pumpApp(tester, server: server, store: MemoryStore());
    await tester.enterText(field('Email'), 'rani@example.com');
    await tapOn(tester, find.text('Lupa kata sandi?'));
    await tapOn(tester, find.text('Kirim kode')); // the email is carried along
    // The code only sets a new password. It does not sign in on its own.
    expect(find.text('Masuk tanpa mengganti'), findsNothing);
    await tester.enterText(field('Kode'), '123456');
    await tester.enterText(field('Kata sandi baru'), 'pendek');
    await tapOn(tester, find.text('Simpan dan masuk'));
    expect(find.text('Pakai minimal 8 karakter'), findsOneWidget);
    await tester.enterText(field('Kata sandi baru'), 'sandi-baru-123');
    await tapOn(tester, find.text('Simpan dan masuk'));

    expect(
        server.requests
            .singleWhere((r) => r.path.endsWith('/password/reset'))
            .data,
        {
          'email': 'rani@example.com',
          'code': '123456',
          'password': 'sandi-baru-123'
        });
    expect(find.byTooltip('Aset'), findsOneWidget);
  });

  testWidgets('home lists bills due this week and pays them', (tester) async {
    final server = FakeServer()
      ..bills = [
        bill('b1', 'Listrik', 450000, -2, assetId: 'a1'),
        bill('b2', 'Cicilan motor', 900000, 1, left: 1),
        bill('b3', 'Internet', 350000, 20),
      ]
      ..overrides['POST /bills/b1/pay'] = (201, {'id': 'new'})
      ..overrides['POST /bills/b2/pay'] =
          (409, {'error': 'Tagihan ini sudah dibayar'});
    await pumpApp(tester, server: server, store: signedIn());

    expect(find.textContaining('terlambat 2 hari'), findsOneWidget);
    expect(find.textContaining('besok, sisa 1x'), findsOneWidget);
    expect(find.text('Internet'), findsNothing);

    await tapOn(tester, find.text('Bayar').first);
    expect(find.text('Berikutnya jatuh tempo ${longDate(inDays(28))}.'),
        findsOneWidget);
    await tester.enterText(field('Jumlah'), '462000');
    await tapOn(tester, find.text('Catat pembayaran'));
    expect(
        server.requests.singleWhere((r) => r.path.endsWith('/b1/pay')).data, {
      'dueDate': apiDate(inDays(-2)),
      'amount': 462000,
      'date': apiDate(DateTime.now()),
      'assetId': 'a1',
    });
    expect(find.text('Catat pembayaran'), findsNothing);

    // The partner already paid this one.
    await tapOn(tester, find.text('Bayar').last);
    expect(find.text('Ini cicilan terakhir.'), findsOneWidget);
    await centre(tester, find.text('Catat pembayaran'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Catat pembayaran'));
    await tester.pump();
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(find.text('Tagihan ini sudah dibayar'), findsOneWidget);
    expect(find.text('Catat pembayaran'), findsNothing);
  });

  testWidgets('an installment is added', (tester) async {
    final server = FakeServer()
      ..overrides['POST /bills'] = (201, {'id': 'new'});
    await pumpApp(tester, server: server, store: signedIn());
    await tapOn(tester, find.text('Tambah tagihan'));
    await tester.enterText(field('Nama tagihan'), 'Cicilan motor');
    await tester.enterText(field('Jumlah'), '900000');
    await tapOn(tester, find.text('Transportasi').last);
    await tapOn(tester, find.text('Tabungan BCA'));
    await tapOn(tester, find.text('Cicilan'));
    await tapOn(tester, find.text('Simpan'));
    expect(find.text('Isi sisa cicilannya'), findsOneWidget);
    await tester.enterText(field('Sisa berapa kali bayar'), '12');
    await tapOn(tester, find.text('Simpan'));
    expect(server.requests.singleWhere((r) => r.method == 'POST').data, {
      'name': 'Cicilan motor',
      'amount': 900000,
      'categoryId': 'c2',
      'assetId': 'a1',
      'frequency': 'monthly',
      'nextDue': apiDate(DateTime.now()),
      'paymentsLeft': 12,
    });
  });

  testWidgets('bills fit a small phone with large text', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final server = FakeServer()
      ..budgetMonth = '2020-01'
      ..bills = [
        bill('b1', 'Listrik dan air rumah orang tua', 12450000, -12, left: 24),
        bill('b2', 'Internet', 350000, 400),
      ]
      ..overrides['DELETE /bills/b2'] = (200, {});
    await pumpApp(tester, server: server, store: signedIn());
    expect(tester.takeException(), isNull);
    await tapOn(tester, find.text('Lihat semua'));
    expect(tester.takeException(), isNull);
    expect(find.text('Terlambat'), findsOneWidget);
    await tapOn(tester, find.text('Bayar').first);
    expect(tester.takeException(), isNull);
    await tester.tapAt(const Offset(160, 5));
    await tester.pumpAndSettle();
    await tapOn(tester, find.text('Internet'));
    expect(tester.takeException(), isNull);
    await tapOn(tester, find.text('Hapus tagihan'));
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();
    expect(server.requests.where((r) => r.method == 'DELETE'), hasLength(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a bill can be started from the + button', (tester) async {
    final server = FakeServer()
      ..overrides['POST /bills'] = (201, {'id': 'new'});
    await pumpApp(tester,
        server: server, store: MemoryStore({'session_token': 'token'}));
    await tester.tap(find.byTooltip('Catat transaksi'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Jumlah'), '350000');
    await tester.tap(find.text('Tagihan'));
    await tester.pumpAndSettle();
    expect(find.text('350.000'), findsOneWidget);

    // And back again, still with the amount.
    await tester.tap(find.text('Pemasukan'));
    await tester.pumpAndSettle();
    expect(find.text('350.000'), findsOneWidget);
    expect(find.text('Masuk ke'), findsOneWidget);
    await tester.tap(find.text('Tagihan'));
    await tester.pumpAndSettle();

    await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama tagihan'), 'Internet');
    await tester.ensureVisible(find.text('Makan & minum').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Makan & minum').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Simpan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    final post = server.requests
        .singleWhere((r) => r.method == 'POST' && r.path.endsWith('/bills'));
    expect((post.data as Map)['amount'], 350000);
    expect((post.data as Map)['name'], 'Internet');
    await tester.pump(const Duration(seconds: 5)); // the message leaves
    await tester.pumpAndSettle();
  });
}
