import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_app.dart';

Map<String, dynamic> group(String code) => {
      'family': {
        'id': 'f1',
        'name': 'Keluarga Wijaya',
        'inviteCode': code,
        'members': [user],
      }
    };

Future<void> openFamily(WidgetTester tester, FakeServer server) async {
  await pumpApp(tester,
      server: server, store: MemoryStore({'session_token': 'token'}));
  await tester.tap(find.byTooltip('Akun'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Keluarga'));
  await tester.pumpAndSettle();
}

Future<void> tapOn(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('someone without a family joins with a code', (tester) async {
    final server = FakeServer()
      ..overrides['GET /me'] = (200, {...user, 'familyId': null})
      ..overrides['GET /family'] = (200, {'family': null})
      ..overrides['POST /family/join'] = (200, group('KODE1234'));
    await openFamily(tester, server);

    await tapOn(tester, find.text('Gabung'));
    expect(find.text('Isi kode undangan'), findsOneWidget);
    expect(server.requests.where((r) => r.path.endsWith('/join')), isEmpty);

    await tester.enterText(
        find.widgetWithText(TextField, 'Kode undangan'), ' KODE1234 ');
    server.overrides['GET /me'] = (200, user);
    server.overrides['GET /family'] = (200, group('KODE1234'));
    await tapOn(tester, find.text('Gabung'));
    final join = server.requests.singleWhere((r) => r.path.endsWith('/join'));
    expect(join.data, {'code': 'KODE1234'});
    expect(find.text('Keluarga Wijaya'), findsOneWidget);
    expect(find.text('Kirim undangan'), findsOneWidget);
  });

  testWidgets('the head makes a new code', (tester) async {
    final server = FakeServer()
      ..overrides['GET /family'] = (200, group('LAMA1234'))
      ..overrides['POST /family/invite-code'] = (200, group('BARU1234'));
    await openFamily(tester, server);
    expect(find.text('LAMA1234'), findsOneWidget);

    server.overrides['GET /family'] = (200, group('BARU1234'));
    await tapOn(tester, find.text('Buat kode baru'));
    await tester.tap(find.widgetWithText(FilledButton, 'Buat kode'));
    await tester.pumpAndSettle();
    expect(find.text('BARU1234'), findsOneWidget);
    expect(find.text('Kode baru siap dibagikan'), findsOneWidget);
  });

  testWidgets('a member cannot make a code, and leaving offers joining again',
      (tester) async {
    final member = {...user, 'role': 'member'};
    final server = FakeServer()
      ..overrides['GET /me'] = (200, member)
      ..overrides['GET /family'] = (200, group('KODE1234'))
      ..overrides['POST /family/leave'] = (200, {});
    await openFamily(tester, server);
    expect(find.text('Buat kode baru'), findsNothing);

    server.overrides['GET /me'] = (200, {...member, 'familyId': null});
    server.overrides['GET /family'] = (200, {'family': null});
    await tapOn(tester, find.text('Keluar dari keluarga'));
    await tester.tap(find.widgetWithText(FilledButton, 'Keluar'));
    await tester.pumpAndSettle();
    expect(find.text('Gabung dengan kode undangan'), findsOneWidget);
  });

  testWidgets('the family page fits a small phone', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await openFamily(tester,
        FakeServer()..overrides['GET /family'] = (200, group('KODE1234')));
    await tapOn(tester, find.text('Keluar dari keluarga'));
  });
}
