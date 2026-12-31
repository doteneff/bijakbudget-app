import 'package:bijak_budget/core/widgets/ui.dart';
import 'package:dio/dio.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:bijak_budget/features/auth/login_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_app.dart';

MemoryStore signedIn([Map<String, String>? extra]) =>
    MemoryStore({'session_token': 'token', ...?extra});

/// What is left this month. On the last day of a month home shows it twice, because the
/// daily allowance is then the same amount.
final monthLeft = find.text('Rp 3.535.000');

void main() {
  testWidgets('the login picture opens only once the page is on screen',
      (tester) async {
    await pumpApp(tester, server: FakeServer(), store: MemoryStore());
    final arch = find.byWidgetPredicate((w) =>
        w is TweenAnimationBuilder<double> &&
        w.duration == const Duration(milliseconds: 1100));
    double end() =>
        tester.widget<TweenAnimationBuilder<double>>(arch).tween.end!;
    expect(end(), 0);

    // Decoding the logo needs real time.
    for (var i = 0; i < 50 && end() == 0; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(end(), 1);
    await tester.pumpAndSettle();
  });

  testWidgets('sign in with a second factor reaches home', (tester) async {
    final server = FakeServer()
      ..overrides['POST /auth/login'] =
          (200, {'mfaRequired': true, 'mfaToken': 'challenge'});
    final store = MemoryStore();
    await pumpApp(tester, server: server, store: store);

    await tester.enterText(field('Email'), 'rani@example.com');
    await tester.enterText(field('Kata sandi'), 'rahasia123');
    await centre(tester, find.text('Masuk'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();
    expect(find.text('Verifikasi dua langkah'), findsOneWidget);
    expect(store.values['session_token'], isNull);

    await tester.enterText(field('Kode'), '123456');
    await tester.tap(find.text('Verifikasi'));
    await tester.pumpAndSettle();
    expect(find.text('Sisa anggaran per hari ini'), findsOneWidget);
    expect(monthLeft, findsWidgets);
    expect(store.values['session_token'], 'new-token');
  });

  testWidgets('a wrong password is explained and stays on login',
      (tester) async {
    final server = FakeServer()
      ..overrides['POST /auth/login'] =
          (401, {'error': 'Email atau kata sandi salah'});
    await pumpApp(tester, server: server, store: MemoryStore());

    await tester.enterText(field('Email'), 'rani@example.com');
    await tester.enterText(field('Kata sandi'), 'salah');
    await centre(tester, find.text('Masuk'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();
    expect(find.text('Email atau kata sandi salah'), findsOneWidget);
    expect(find.text('Lanjutkan dengan Yahoo'), findsOneWidget);
  });

  testWidgets('recording an expense sends the amount, category and date',
      (tester) async {
    final server = FakeServer();
    await pumpApp(tester, server: server, store: signedIn());

    await tester.tap(find.byTooltip('Hari sebelumnya'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Catat transaksi'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Jumlah'), '45000');
    expect(find.text('45.000'), findsOneWidget);
    await tester.tap(find.text('Makan & minum').last);
    await tester.pumpAndSettle();
    await centre(tester, find.text('Simpan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    final sent =
        server.requests.singleWhere((r) => r.method == 'POST').data as Map;
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    expect(sent['amount'], 45000);
    expect(sent['type'], 'expense');
    expect(sent['categoryId'], 'c1');
    expect(sent['date'], yesterday.toIso8601String().substring(0, 10));
  });

  testWidgets('switching to the family book changes the requested scope',
      (tester) async {
    final server = FakeServer();
    await pumpApp(tester, server: server, store: signedIn());
    await tester.tap(find.byTooltip('Ganti ke buku keluarga'));
    await tester.pumpAndSettle();
    expect(
        server.requests
            .lastWhere((r) => r.path.endsWith('/summary'))
            .queryParameters['scope'],
        'family');
  });

  testWidgets('a month without a budget asks for one and saves it',
      (tester) async {
    final server = FakeServer()..budget = null;
    await pumpApp(tester, server: server, store: signedIn());

    await tester.tap(find.text('Isi anggaran'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Anggaran awal'), '3000000');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    final put = server.requests.singleWhere((r) => r.method == 'PUT');
    expect(put.path, contains('/budgets/'));
    expect((put.data as Map)['amount'], 3000000);
  });

  testWidgets('every tab opens', (tester) async {
    await pumpApp(tester, server: FakeServer(), store: signedIn());
    for (final (tab, content) in [
      ('Transaksi', 'Belanja mingguan'),
      ('Aset', 'Total aset'),
      ('Akun', 'Tagihan rutin'),
    ]) {
      await tester.tap(find.byTooltip(tab));
      await tester.pumpAndSettle();
      expect(find.text(content), findsOneWidget);
    }
    for (final (link, content) in [
      ('Tagihan rutin', 'Tambah tagihan'),
      ('Kategori', 'Pengeluaran'),
      ('Keamanan', 'Kunci biometrik'),
      ('Keluarga', 'Gabung dengan kode undangan'),
    ]) {
      await tester.tap(find.text(link));
      await tester.pumpAndSettle();
      expect(find.text(content), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
    }
  });

  testWidgets(
      'tapping a calendar day filters the list and tapping it again resets',
      (tester) async {
    final month = DateTime.now().toIso8601String().substring(0, 8);
    final server = FakeServer()
      ..overrides['GET /transactions'] = (
        200,
        [
          txn('a', 'Nasi uduk', 20000, categories[0], date: '${month}05'),
          txn('b', 'Bus kota', 4000, categories[1], date: '${month}03'),
        ]
      );
    await pumpApp(tester, server: server, store: signedIn());
    await tester.tap(find.byTooltip('Transaksi'));
    await tester.pumpAndSettle();
    expect(find.text('Nasi uduk', skipOffstage: false), findsOneWidget);
    expect(find.text('Bus kota', skipOffstage: false), findsOneWidget);

    final day = find.bySemanticsLabel(RegExp(r'^3 .*keluar Rp 4\.000$'));
    await centre(tester, day);
    await tester.pumpAndSettle();
    await tester.tap(day);
    await tester.pumpAndSettle();
    expect(find.text('Nasi uduk', skipOffstage: false), findsNothing);
    expect(find.text('Bus kota', skipOffstage: false), findsOneWidget);

    await centre(tester, day);
    await tester.pumpAndSettle();
    await tester.tap(day);
    await tester.pumpAndSettle();
    expect(find.text('Nasi uduk', skipOffstage: false), findsOneWidget);
  });

  testWidgets('another day offers a way back to today', (tester) async {
    await pumpApp(tester, server: FakeServer(), store: signedIn());
    expect(find.text('Hari ini'), findsNothing);
    await tester.tap(find.byTooltip('Hari sebelumnya'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hari ini'));
    await tester.pumpAndSettle();
    expect(find.text('Hari ini'), findsNothing);
    expect(find.textContaining('Hari ini, '), findsOneWidget);
  });

  testWidgets('the dock folds only when asked, never by scrolling',
      (tester) async {
    await pumpApp(tester, server: FakeServer(), store: signedIn());
    for (final dy in [-300.0, 300.0]) {
      await tester.drag(find.byType(Scrollable).first, Offset(0, dy));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Tampilkan menu'), findsNothing);
    }
    await tester.tap(find.byTooltip('Beranda'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Tampilkan menu'), findsNothing);

    await tester.tap(find.byTooltip('Sembunyikan menu'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 300));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Tampilkan menu'), findsOneWidget);
    await tester.tap(find.byTooltip('Tampilkan menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Aset'));
    await tester.pumpAndSettle();
    expect(find.text('Total aset'), findsOneWidget);
  });

  testWidgets('day and night switch from the header and are remembered',
      (tester) async {
    final store = signedIn();
    await pumpApp(tester, server: FakeServer(), store: store);
    await tester.tap(find.byTooltip('Mode gelap'));
    await tester.pumpAndSettle();
    expect(store.values['theme_mode'], 'dark');
    await tester.tap(find.byTooltip('Mode terang'));
    await tester.pumpAndSettle();
    expect(store.values['theme_mode'], 'light');
  });

  testWidgets('any wallet card opens at the top and the last one goes back',
      (tester) async {
    await pumpApp(tester, server: FakeServer(), store: signedIn());
    await tester.tap(find.byTooltip('Aset'));
    await tester.pumpAndSettle();
    double y(String name) => tester.getTopLeft(find.text(name).last).dy;
    final top = y('Tabungan BCA');
    for (final name in ['Dompet', 'Reksa dana', 'Tabungan BCA']) {
      await centre(tester, find.text(name).last);
      await tester.tap(find.text(name).last);
      await tester.pumpAndSettle();
      final others = ['Tabungan BCA', 'Reksa dana', 'Dompet']..remove(name);
      expect(y(name), lessThan(y(others[0])));
      expect(y(others[0]), lessThan(y(others[1])));
    }
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 600));
    await tester.pumpAndSettle();
    expect(y('Tabungan BCA'), top);
  });

  testWidgets('a transaction opens for reading, and only then for editing',
      (tester) async {
    const note = 'Makan siang bareng tim, bagian Dini belum dibayar';
    final server = FakeServer();
    final summary =
        server.answer('GET /summary', '2026-12-08') as Map<String, dynamic>;
    summary['transactions'] = [
      {...txn('t1', 'Nasi padang', 32000, categories[0]), 'note': note}
    ];
    server.overrides['GET /summary'] = (200, summary);
    await pumpApp(tester, server: server, store: signedIn());

    Future<void> open() async {
      await tester.scrollUntilVisible(find.text('Nasi padang'), 150,
          scrollable: find.byType(Scrollable).first);
      await centre(tester, find.text('Nasi padang'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nasi padang'));
      await tester.pumpAndSettle();
    }

    await open();
    expect(find.text(note), findsWidgets);
    expect(find.text('Simpan'), findsNothing);
    await tester.tap(find.text('Ubah'));
    await tester.pumpAndSettle();
    expect(find.text('Ubah transaksi'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await open();
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    expect(server.requests.where((r) => r.method == 'DELETE'), isEmpty);
    await tester.tap(find.text('Hapus').last);
    await tester.pumpAndSettle();
    expect(server.requests.singleWhere((r) => r.method == 'DELETE').path,
        '/api/v1/transactions/t1');
  });

  testWidgets('a receipt photo is sent once the expense is saved, and retried',
      (tester) async {
    ImagePickerPlatform.instance = FakePicker();
    final server = FakeServer()
      ..overrides['POST /transactions'] = (201, {'id': 'new'})
      ..overrides['POST /transactions/new/receipt'] =
          (500, {'error': 'Terjadi kesalahan di server'});
    await pumpApp(tester, server: server, store: signedIn());
    await tester.tap(find.byTooltip('Catat transaksi'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Jumlah'), '45000');
    await tester.tap(find.text('Makan & minum').last);
    await tester.pumpAndSettle();
    await centre(tester, find.text('Galeri'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Galeri'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Lihat foto'), findsOneWidget);

    Future<void> save() async {
      await centre(tester, find.text('Simpan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();
    }

    await save();
    expect(find.textContaining('Transaksi tersimpan, tetapi fotonya belum.'),
        findsOneWidget);
    server.overrides.remove('POST /transactions/new/receipt');
    ScaffoldMessenger.of(tester.element(find.text('Simpan'))).clearSnackBars();
    await tester.pumpAndSettle();
    await save();
    // The retry updates the saved entry instead of recording it a second time.
    expect(
        server.requests
            .where((r) => r.method != 'GET')
            .map((r) => '${r.method} ${r.path.replaceFirst('/api/v1', '')}'),
        [
          'POST /transactions',
          'POST /transactions/new/receipt',
          'PUT /transactions/new',
          'POST /transactions/new/receipt',
        ]);
    final form =
        server.requests.lastWhere((r) => r.method == 'POST').data as FormData;
    expect(form.files.single.key, 'receipt');
    expect(form.files.single.value.length, onePixel.length);
  });

  test('budget levels change at half, eighty percent and the limit', () {
    BudgetLevel at(double spent) => BudgetLevel.of(spent, 100);
    expect(
        [0, 1, 49.9, 50, 79.9, 80, 100, 100.1].map((s) => at(s.toDouble())), [
      BudgetLevel.unused,
      BudgetLevel.safe,
      BudgetLevel.safe,
      BudgetLevel.half,
      BudgetLevel.half,
      BudgetLevel.tight,
      BudgetLevel.tight,
      BudgetLevel.over,
    ]);
  });

  testWidgets('the profile photo is changed and removed by tapping it',
      (tester) async {
    ImagePickerPlatform.instance = FakePicker();
    final server = FakeServer()
      ..overrides['POST /me/avatar'] =
          (200, {...user, 'avatarUrl': '/uploads/avatars/a.png'})
      ..overrides['DELETE /me/avatar'] = (200, user);
    await pumpApp(tester, server: server, store: signedIn());
    await tester.tap(find.byTooltip('Akun'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit profil'));
    await tester.pumpAndSettle();
    Future<void> choose(String label) async {
      await tester.tap(find.byTooltip('Foto profil'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    await tester.tap(find.byTooltip('Foto profil'));
    await tester.pumpAndSettle();
    expect(find.text('Lihat foto'), findsNothing);
    expect(find.text('Hapus foto'), findsNothing);
    await tester.tap(find.text('Pilih dari galeri'));
    await tester.pumpAndSettle();
    expect(server.requests.any((r) => r.path.endsWith('/me/avatar')), isTrue);

    await choose('Lihat foto');
    expect(find.byType(InteractiveViewer), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await choose('Hapus foto');
    expect(server.requests.any((r) => r.method == 'DELETE'), isFalse);
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    expect(server.requests.any((r) => r.method == 'DELETE'), isTrue);
    await tester.tap(find.byTooltip('Foto profil'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus foto'), findsNothing);
  });

  testWidgets('the avatar opens the account from any tab', (tester) async {
    await pumpApp(tester, server: FakeServer(), store: signedIn());
    for (final tab in ['Beranda', 'Transaksi', 'Laporan', 'Aset']) {
      if (tab != 'Beranda') {
        await tester.tap(find.byTooltip(tab));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.byTooltip('Buka akun'));
      await tester.pumpAndSettle();
      expect(find.text('Keamanan'), findsOneWidget, reason: tab);
    }
  });

  testWidgets('an asset is added with a kind tile', (tester) async {
    final server = FakeServer()
      ..overrides['POST /assets'] = (201, {'id': 'new'});
    await pumpApp(tester, server: server, store: signedIn());
    await tester.tap(find.byTooltip('Aset'));
    await tester.pumpAndSettle();
    await centre(tester, find.text('Tambah aset'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tambah aset'));
    await tester.pumpAndSettle();

    await tester.enterText(field('Saldo'), '7500000');
    // The wallet card behind the sheet names its kind too.
    await tester.tap(find.text('Investasi').last);
    await tester.pumpAndSettle();
    await centre(tester, find.text('Simpan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('Isi namanya'), findsOneWidget);

    await tester.enterText(field('Nama aset'), 'Emas');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    final sent = server.requests
        .lastWhere((r) => r.method == 'POST' && r.path.endsWith('/assets'))
        .data as Map;
    expect(sent['type'], 'investment');
    expect(sent['value'], 7500000);
    expect(find.text('Total aset'), findsOneWidget);
  });

  testWidgets('an open wallet card leads to editing it', (tester) async {
    final server = FakeServer()
      ..overrides['GET /assets'] = (
        200,
        [
          {'id': 'a1', 'name': 'BCA', 'type': 'bank', 'value': 900000},
          {'id': 'a2', 'name': 'Dompet', 'type': 'cash', 'value': 100000},
        ]
      );
    await pumpApp(tester, server: server, store: signedIn());
    await tester.tap(find.byTooltip('Aset'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dompet'));
    await tester.pumpAndSettle();
    await centre(tester, find.byTooltip('Ubah Dompet'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Ubah Dompet'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus aset'), findsOneWidget);
    expect(find.text('100.000'), findsOneWidget);
  });

  testWidgets('an iPhone browser is told how to install the app',
      (tester) async {
    const title = 'Pasang dulu di iPhone';
    await pumpApp(tester, server: FakeServer(), store: MemoryStore());
    expect(find.text(title), findsNothing);
    await tester.pumpWidget(const SizedBox());

    await pumpApp(tester,
        server: FakeServer(),
        store: MemoryStore(),
        overrides: [installHintProvider.overrideWithValue(true)]);
    expect(find.text(title), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the biometric lock hides data until the check passes',
      (tester) async {
    final device = FakeDeviceAuth();
    await pumpApp(tester,
        server: FakeServer(),
        store: signedIn({'biometric_lock': 'true'}),
        deviceAuth: device);
    expect(find.text('Terkunci'), findsOneWidget);
    expect(monthLeft, findsNothing);

    device.succeed = true;
    await tester.tap(find.text('Buka kunci'));
    await tester.pumpAndSettle();
    expect(monthLeft, findsWidgets);
  });

  testWidgets('a rejected session returns to login', (tester) async {
    final server = FakeServer()
      ..overrides['GET /summary'] = (401, {'error': 'Silakan masuk kembali'});
    final store = signedIn();
    await pumpApp(tester, server: server, store: store);
    expect(find.text('Lanjutkan dengan Google'), findsOneWidget);
    expect(store.values['session_token'], isNull);
  });

  testWidgets('an unreachable server offers a retry', (tester) async {
    final server = FakeServer()..overrides['GET /me'] = (500, {'error': 'x'});
    final store = signedIn();
    await pumpApp(tester, server: server, store: store);
    expect(find.text('Server tidak terjangkau'), findsOneWidget);
    expect(store.values['session_token'], 'token');

    server.overrides.clear();
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(monthLeft, findsWidgets);
  });

  testWidgets('registering and resetting a password reach home',
      (tester) async {
    final server = FakeServer()
      ..overrides['POST /auth/register'] = (200, {'token': 'a', 'user': user})
      ..overrides['POST /auth/password/reset'] =
          (200, {'token': 'b', 'user': user});
    await pumpApp(tester, server: server, store: MemoryStore());
    await centre(tester, find.text('Belum punya akun? Daftar'));
    await tester.tap(find.text('Belum punya akun? Daftar'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Nama'), 'Rani');
    await tester.enterText(field('Email'), 'rani@example.com');
    await tester.enterText(field('Kata sandi'), 'rahasia123');
    await tester.enterText(field('Ulangi kata sandi'), 'rahasia12');
    await centre(tester, find.text('Daftar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();
    expect(find.text('Kata sandinya belum sama'), findsOneWidget);
    expect(server.requests.any((r) => r.path.contains('/register')), isFalse);

    await tester.enterText(field('Ulangi kata sandi'), 'rahasia123');
    await centre(tester, find.text('Daftar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Kode'), '123456');
    await tester.tap(find.text('Buat akun'));
    await tester.pumpAndSettle();
    expect(monthLeft, findsWidgets);
    expect(find.text('Mulai bijak hari ini.'), findsNothing);

    await tester.tap(find.byTooltip('Akun'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Keluar'), 200,
        scrollable: find.byType(Scrollable).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Keluar'));
    await tester.pumpAndSettle();

    await centre(tester, find.text('Lupa kata sandi?'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lupa kata sandi?'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Email'), 'rani@example.com');
    await tester.tap(find.text('Kirim kode'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Kode'), '123456');
    await tester.enterText(field('Kata sandi baru'), 'sandi-baru-123');
    await centre(tester, find.text('Simpan dan masuk'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan dan masuk'));
    await tester.pumpAndSettle();
    expect(find.text('Buat kata sandi baru.'), findsNothing);
    expect(find.byTooltip('Beranda'), findsOneWidget);
  });

  testWidgets('the last book is remembered after a restart', (tester) async {
    final store = signedIn();
    String? scope(FakeServer s) => s.requests
        .lastWhere((r) => r.path.endsWith('/summary'))
        .queryParameters['scope'] as String?;

    var server = FakeServer();
    await pumpApp(tester, server: server, store: store);
    expect(scope(server), 'personal');
    await tester.tap(find.byTooltip('Ganti ke buku keluarga'));
    await tester.pumpAndSettle();
    expect(scope(server), 'family');
    await tester.pumpWidget(const SizedBox());

    server = FakeServer();
    await pumpApp(tester, server: server, store: store);
    expect(scope(server), 'family');
  });

  testWidgets('being removed from the family falls back to the personal book',
      (tester) async {
    final server = FakeServer();
    await pumpApp(tester, server: server, store: signedIn());
    await tester.tap(find.byTooltip('Ganti ke buku keluarga'));
    await tester.pumpAndSettle();

    server.overrides['GET /me'] = (200, {...user, 'familyId': null});
    await tester.fling(find.byType(ListView).first, const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
    expect(find.text('Buku pribadi'), findsNothing);
    expect(find.text('Buku keluarga'), findsNothing);
    expect(
        server.requests
            .lastWhere((r) => r.path.endsWith('/summary'))
            .queryParameters['scope'],
        'personal');
  });

  testWidgets('the card for a missing budget spans the page', (tester) async {
    // The test font is wide enough to fill the card by itself.
    tester.platformDispatcher.textScaleFactorTestValue = 0.4;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpApp(tester,
        server: FakeServer()..budget = null, store: signedIn());
    final card = tester.getRect(find.ancestor(
        of: find.textContaining('Belum ada anggaran'),
        matching: find.byType(Aura)));
    final page = tester.getRect(find.byType(ListView).first);
    expect(card.left - page.left, 16);
    expect(page.right - card.right, 16);
  });

  testWidgets('the login banner reaches both sides in the desktop frame',
      (tester) async {
    tester.view.physicalSize = const Size(480, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(tester, server: FakeServer(), store: MemoryStore());
    expect(tester.getSize(find.byType(Aura)).width, 480);
  });

  testWidgets('the sign-in headline is centred', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(tester, server: FakeServer(), store: MemoryStore({}));
    final headline = find.textContaining('Bijak atur budget');
    expect(tester.getCenter(headline).dx, moreOrLessEquals(195, epsilon: 1));
  });
}
