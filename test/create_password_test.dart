import 'package:bijak_budget/core/providers/session_provider.dart';
import 'package:bijak_budget/core/services/social_sign_in.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_app.dart';

final withoutPassword = {...user, 'hasPassword': false};
final step = find.text('Buat kata sandi dulu.');
final home = find.text('Sisa anggaran per hari ini');

class FakeSocial extends SocialSignIn {
  @override
  Future<String?> googleIdToken() async => 'google-token';
}

/// Someone already signed in, whose account has no password yet.
FakeServer serverWithoutPassword() => FakeServer()
  ..overrides['GET /me'] = (200, withoutPassword)
  ..overrides['PUT /me/password'] =
      (200, {'token': 'after-password', 'user': user});

MemoryStore signedIn([Map<String, String>? extra]) =>
    MemoryStore({'session_token': 'token', ...?extra});

Future<void> press(WidgetTester tester, String label) async {
  await centre(tester, find.text(label));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

Future<void> save(WidgetTester tester, String password, String repeat) async {
  await tester.enterText(field('Kata sandi'), password);
  await tester.enterText(field('Ulangi kata sandi'), repeat);
  await press(tester, 'Simpan dan lanjutkan');
}

void main() {
  testWidgets('a new Google sign-in creates a password before home',
      (tester) async {
    final server = serverWithoutPassword()
      ..overrides['POST /auth/google'] =
          (200, {'token': 'google-session', 'user': withoutPassword});
    final store = MemoryStore();
    await pumpApp(tester, server: server, store: store, overrides: [
      socialProvider.overrideWithValue(FakeSocial()),
    ]);
    await press(tester, 'Lanjutkan dengan Google');
    expect(step, findsOneWidget);
    expect(home, findsNothing);
    expect(find.text('rani@example.com'), findsOneWidget);

    await save(tester, 'sandi-baru', 'sandi-baru');
    final sent = server.requests.singleWhere((r) => r.method == 'PUT');
    expect(sent.path, endsWith('/me/password'));
    expect((sent.data as Map)['newPassword'], 'sandi-baru');
    expect(step, findsNothing);
    expect(home, findsOneWidget);
    // The server ends the old session, so the app must carry on with the new one.
    expect(store.values['session_token'], 'after-password');
    expect(
        server.requests.last.headers['Authorization'], 'Bearer after-password');
  });

  testWidgets('someone already signed in gets the step on the next start',
      (tester) async {
    await pumpApp(tester, server: serverWithoutPassword(), store: signedIn());
    expect(step, findsOneWidget);
    expect(home, findsNothing);
  });

  testWidgets('an account with a password goes straight home', (tester) async {
    await pumpApp(tester, server: FakeServer(), store: signedIn());
    expect(step, findsNothing);
    expect(home, findsOneWidget);
  });

  testWidgets('a short or mistyped password is not sent', (tester) async {
    final server = serverWithoutPassword();
    await pumpApp(tester, server: server, store: signedIn());
    await save(tester, 'pendek', 'beda');
    expect(find.text('Pakai minimal 8 karakter'), findsOneWidget);
    expect(find.text('Kata sandinya belum sama'), findsOneWidget);
    expect(server.requests.where((r) => r.method == 'PUT'), isEmpty);
  });

  testWidgets('a failed save is explained and can be tried again',
      (tester) async {
    final server = serverWithoutPassword()
      ..overrides['PUT /me/password'] = (500, {'error': 'Server bermasalah'});
    final store = signedIn();
    await pumpApp(tester, server: server, store: store);
    await save(tester, 'sandi-baru', 'sandi-baru');
    expect(find.text('Server bermasalah'), findsOneWidget);
    expect(step, findsOneWidget);
    expect(store.values['session_token'], 'token');

    server.overrides['PUT /me/password'] =
        (200, {'token': 'after-password', 'user': user});
    await press(tester, 'Simpan dan lanjutkan');
    expect(home, findsOneWidget);
  });

  testWidgets('logging out is possible without a password', (tester) async {
    final store = signedIn();
    await pumpApp(tester, server: serverWithoutPassword(), store: store);
    await press(tester, 'Keluar dari akun');
    expect(find.text('Lanjutkan dengan Google'), findsOneWidget);
    expect(store.values['session_token'], isNull);
  });

  testWidgets('a second factor comes before the step', (tester) async {
    final server = serverWithoutPassword()
      ..overrides['POST /auth/google'] =
          (200, {'mfaRequired': true, 'mfaToken': 'challenge'})
      ..overrides['POST /auth/2fa/verify'] =
          (200, {'token': 'mfa-session', 'user': withoutPassword});
    await pumpApp(tester, server: server, store: MemoryStore(), overrides: [
      socialProvider.overrideWithValue(FakeSocial()),
    ]);
    await press(tester, 'Lanjutkan dengan Google');
    expect(step, findsNothing);
    await tester.enterText(field('Kode'), '123456');
    await press(tester, 'Verifikasi');
    expect(step, findsOneWidget);
  });

  testWidgets('the biometric lock covers the step and stays on after it',
      (tester) async {
    final device = FakeDeviceAuth();
    final store = signedIn({'biometric_lock': 'true'});
    await pumpApp(tester,
        server: serverWithoutPassword(), store: store, deviceAuth: device);
    expect(find.text('Terkunci'), findsOneWidget);
    expect(step, findsNothing);

    device.succeed = true;
    await press(tester, 'Buka kunci');
    expect(step, findsOneWidget);
    await save(tester, 'sandi-baru', 'sandi-baru');
    expect(home, findsOneWidget);
    expect(store.values['biometric_lock'], 'true');
  });
}
