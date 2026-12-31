import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_app.dart';

void main() {
  late FakeServer server;

  Iterable<Object?> sent(String path) =>
      server.requests.where((r) => r.path.endsWith(path)).map((r) => r.data);

  Future<void> press(WidgetTester tester, String label) async {
    await centre(tester, find.text(label));
    await tester.pumpAndSettle();
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  /// Fills in the details and asks for the code.
  Future<MemoryStore> start(WidgetTester tester) async {
    final store = MemoryStore();
    await pumpApp(tester, server: server, store: store);
    await press(tester, 'Belum punya akun? Daftar');
    await tester.enterText(field('Nama'), 'Rani');
    await tester.enterText(field('Email'), 'rani@example.com');
    await tester.enterText(field('Kata sandi'), 'rahasia123');
    await tester.enterText(field('Ulangi kata sandi'), 'rahasia123');
    await press(tester, 'Daftar');
    return store;
  }

  setUp(() => server = FakeServer()
    ..overrides['POST /auth/register'] =
        (201, {'token': 'new-token', 'user': user}));

  testWidgets('an account is made only with the emailed code', (tester) async {
    final store = await start(tester);
    expect(sent('/register/code'), [
      {'email': 'rani@example.com'}
    ]);
    expect(find.text('Cek email kamu.'), findsOneWidget);
    expect(find.textContaining('rani@example.com'), findsOneWidget);

    await tester.enterText(field('Kode'), '123');
    await press(tester, 'Buat akun');
    expect(find.text('Masukkan 6 angka dari email'), findsOneWidget);
    expect(sent('/auth/register'), isEmpty);

    server.overrides['POST /auth/register'] =
        (401, {'error': 'Kode salah atau kedaluwarsa'});
    await tester.enterText(field('Kode'), '000000');
    await press(tester, 'Buat akun');
    expect(find.text('Kode salah atau kedaluwarsa'), findsOneWidget);
    expect(store.values['session_token'], isNull);

    server.overrides['POST /auth/register'] =
        (201, {'token': 'new-token', 'user': user});
    await tester.enterText(field('Kode'), '123456');
    await press(tester, 'Buat akun');
    expect(sent('/auth/register').last, {
      'name': 'Rani',
      'email': 'rani@example.com',
      'password': 'rahasia123',
      'code': '123456',
    });
    expect(store.values['session_token'], 'new-token');
    expect(find.byTooltip('Beranda'), findsOneWidget);
  });

  testWidgets('going back keeps the details and the code already sent',
      (tester) async {
    await start(tester);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Rani'), findsOneWidget);
    await press(tester, 'Daftar');
    expect(find.text('Cek email kamu.'), findsOneWidget);
    expect(sent('/register/code'), hasLength(1));

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.enterText(field('Email'), 'rani.w@example.com');
    await press(tester, 'Daftar');
    expect(sent('/register/code').last, {'email': 'rani.w@example.com'});

    await press(tester, 'Kirim ulang kode');
    expect(sent('/register/code'), hasLength(3));
    expect(find.text('Kode baru dikirim'), findsOneWidget);
  });

  testWidgets('a code that cannot be sent keeps the details on screen',
      (tester) async {
    const message = 'Email kode tidak bisa dikirim.';
    server.overrides['POST /auth/register/code'] = (503, {'error': message});
    await start(tester);
    expect(find.text(message), findsOneWidget);
    expect(find.text('Cek email kamu.'), findsNothing);
    expect(find.text('Rani'), findsOneWidget);
  });
}
