import 'package:bijak_budget/core/providers/session_provider.dart';
import 'package:bijak_budget/core/services/api_client.dart';
import 'package:bijak_budget/core/theme/app_theme.dart';
import 'package:bijak_budget/features/profile/security_screen.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_app.dart';

const wrong = 'Kata sandi saat ini salah';
const locked = 'Terlalu banyak percobaan. Coba lagi dalam 15 menit.';

/// Shows the security screen on its own. In the full app an account without a
/// password is held at the create-password step.
Future<MemoryStore> pumpSecurity(WidgetTester tester, FakeServer server,
    {bool hasPassword = true}) async {
  server.overrides['POST /auth/login'] = (
    200,
    {
      'token': 'token',
      'user': {...user, 'hasPassword': hasPassword}
    }
  );
  server.overrides.putIfAbsent(
      'PUT /me/password', () => (200, {'token': 'new', 'user': user}));
  final store = MemoryStore();
  final container = ProviderContainer(overrides: [
    apiProvider.overrideWithValue(ApiClient(
        dio: Dio(BaseOptions(baseUrl: 'http://test'))
          ..httpClientAdapter = server)),
    storeProvider.overrideWithValue(store),
    deviceAuthProvider.overrideWithValue(FakeDeviceAuth()),
  ]);
  addTearDown(container.dispose);
  await tester.runAsync(
      () => container.read(sessionProvider.notifier).login('a@b.id', 'x'));
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: MaterialApp(theme: AppTheme.light, home: const SecurityScreen()),
  ));
  await tester.pumpAndSettle();
  await tester
      .tap(find.text(hasPassword ? 'Ganti kata sandi' : 'Buat kata sandi'));
  await tester.pumpAndSettle();
  return store;
}

Future<void> fill(WidgetTester tester,
    {String? current, required String next, String? repeat}) async {
  if (current != null) {
    await tester.enterText(field('Kata sandi saat ini'), current);
  }
  await tester.enterText(field('Kata sandi baru'), next);
  await tester.enterText(field('Ulangi kata sandi'), repeat ?? next);
  await submit(tester);
}

Future<void> submit(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Simpan'));
  await tester.tap(find.text('Simpan'));
  await tester.pumpAndSettle();
}

Iterable<RequestOptions> sent(FakeServer server) =>
    server.requests.where((r) => r.method == 'PUT');

void main() {
  testWidgets('the Keamanan card mentions the password, also with 2FA on',
      (tester) async {
    final server = FakeServer()
      ..overrides['GET /me'] = (200, {...user, 'totpEnabled': true});
    await pumpApp(tester,
        server: server, store: MemoryStore({'session_token': 'token'}));
    await tester.tap(find.byTooltip('Akun'));
    await tester.pumpAndSettle();
    expect(find.text('Kata sandi dan kunci'), findsOneWidget);
  });

  testWidgets('changing a password sends both and keeps the new session',
      (tester) async {
    final server = FakeServer();
    final store = await pumpSecurity(tester, server);
    await fill(tester, current: 'sandi-lama', next: 'sandi-baru');
    expect(sent(server).single.data,
        {'currentPassword': 'sandi-lama', 'newPassword': 'sandi-baru'});
    expect(store.values['session_token'], 'new');
    expect(find.text('Kata sandi disimpan'), findsOneWidget);
    expect(field('Kata sandi baru'), findsNothing);
  });

  testWidgets('an account without a password is not asked for one',
      (tester) async {
    final server = FakeServer();
    final store = await pumpSecurity(tester, server, hasPassword: false);
    expect(field('Kata sandi saat ini'), findsNothing);
    await fill(tester, next: 'sandi-baru');
    expect((sent(server).single.data as Map)['newPassword'], 'sandi-baru');
    expect(store.values['session_token'], 'new');
    expect(find.text('Ganti kata sandi'), findsOneWidget);
  });

  testWidgets('missing, short or mistyped entries are not sent',
      (tester) async {
    final server = FakeServer();
    await pumpSecurity(tester, server);
    await fill(tester, next: 'pendek', repeat: 'beda');
    expect(find.text('Masukkan kata sandi saat ini'), findsOneWidget);
    expect(find.text('Pakai minimal 8 karakter'), findsOneWidget);
    expect(find.text('Kata sandinya belum sama'), findsOneWidget);
    expect(sent(server), isEmpty);
  });

  for (final (status, message) in [(400, wrong), (429, locked)]) {
    testWidgets('$status is explained at the current password, then retried',
        (tester) async {
      final server = FakeServer()
        ..overrides['PUT /me/password'] = (status, {'error': message});
      await pumpSecurity(tester, server);
      await fill(tester, current: 'sandi-lama', next: 'sandi-baru');
      expect(
          find.descendant(
              of: field('Kata sandi saat ini'), matching: find.text(message)),
          findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);

      server.overrides['PUT /me/password'] =
          (200, {'token': 'new', 'user': user});
      await submit(tester);
      expect(find.text('Kata sandi disimpan'), findsOneWidget);
    });
  }

  testWidgets('another failure is explained inside the form', (tester) async {
    final server = FakeServer()
      ..overrides['PUT /me/password'] = (500, {'error': 'Server bermasalah'});
    await pumpSecurity(tester, server);
    await fill(tester, current: 'sandi-lama', next: 'sandi-baru');
    expect(find.text('Server bermasalah'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    expect(field('Kata sandi baru'), findsOneWidget);
  });
}
