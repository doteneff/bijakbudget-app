import 'dart:convert';
import 'dart:typed_data';

import 'package:bijak_budget/core/providers/session_provider.dart';
import 'package:bijak_budget/core/services/api_client.dart';
import 'package:bijak_budget/core/services/device_auth.dart';
import 'package:bijak_budget/core/services/local_store.dart';
import 'package:bijak_budget/main.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:intl/date_symbol_data_local.dart';

class MemoryStore implements LocalStore {
  final Map<String, String> values;
  MemoryStore([Map<String, String>? initial]) : values = {...?initial};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String? value) async =>
      value == null ? values.remove(key) : values[key] = value;
}

/// The smallest valid PNG.
final onePixel = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==');

class FakePicker extends ImagePickerPlatform {
  @override
  Future<XFile?> getImageFromSource(
          {required ImageSource source,
          ImagePickerOptions options = const ImagePickerOptions()}) async =>
      XFile.fromData(onePixel, name: 'struk.png');
}

class FakeDeviceAuth extends DeviceAuth {
  bool succeed = false;

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<bool> confirm(String reason) async => succeed;
}

final user = {
  'id': 'u1',
  'name': 'Rani Wijaya',
  'email': 'rani@example.com',
  'familyId': 'f1',
  'role': 'head',
  'hasPassword': true,
};

final categories = [
  {
    'id': 'c1',
    'name': 'Makan & minum',
    'icon': 'food',
    'monthlyLimit': 2000000
  },
  {
    'id': 'c2',
    'name': 'Transportasi',
    'icon': 'transport',
    'monthlyLimit': 600000
  },
  {'id': 'c3', 'name': 'Gaji', 'icon': 'salary', 'isIncome': true},
];

Map<String, dynamic> txn(
        String id, String title, num amount, Map<String, dynamic> category,
        {String date = '2026-12-08'}) =>
    {
      'id': id,
      'title': title,
      'amount': amount,
      'type': 'expense',
      'categoryId': category['id'],
      'category': category,
      'memberId': 'u1',
      'date': date,
    };

/// Answers like the API and records what was sent.
class FakeServer implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  final overrides = <String, (int, Object)>{};
  double? budget = 5000000;
  String? budgetMonth;
  List<Map<String, dynamic>> bills = [];

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    requests.add(options);
    final path = options.path.replaceFirst('/api/v1', '');
    final key = '${options.method} $path';
    final (status, body) =
        overrides[key] ?? (200, answer(key, options.queryParameters['date']));
    return ResponseBody.fromString(jsonEncode(body), status, headers: {
      'content-type': ['application/json'],
    });
  }

  Object answer(String key, [Object? date]) {
    final entries = [
      txn('t1', 'Nasi padang', 32000, categories[0]),
      txn('t2', 'Ojek ke kantor', 18000, categories[1]),
    ];
    switch (key) {
      case 'GET /me':
        return user;
      case 'POST /auth/login':
      case 'POST /auth/2fa/verify':
        return {'token': 'new-token', 'user': user};
      case 'GET /categories':
        return categories;
      case 'GET /transactions':
        return [
          ...entries,
          txn('t3', 'Belanja mingguan', 415000, categories[0],
              date: '2026-12-06'),
        ];
      case 'GET /summary':
        return {
          'date': date,
          'budget': budget,
          'budgetMonth': budgetMonth,
          'daySpent': 50000,
          'dayIncome': 0,
          'spentToDate': 1465000,
          'leftAtDate': budget == null ? null : budget! - 1465000,
          'monthSpent': 1465000,
          'monthLeft': budget == null ? null : budget! - 1465000,
          'monthIncome': 0,
          'categories': [
            {'categoryId': 'c1', 'spent': 1180000},
            {'categoryId': 'c2', 'spent': 285000},
          ],
          'transactions': entries,
        };
      case 'GET /bills':
        return bills;
      case 'GET /assets':
        return [
          {
            'id': 'a1',
            'name': 'Tabungan BCA',
            'type': 'bank',
            'value': 24500000
          },
          {
            'id': 'a2',
            'name': 'Reksa dana',
            'type': 'investment',
            'value': 12000000
          },
          {'id': 'a3', 'name': 'Dompet', 'type': 'cash', 'value': 350000},
        ];
      default:
        return {};
    }
  }

  @override
  void close({bool force = false}) {}
}

Future<void> pumpApp(
  WidgetTester tester, {
  required FakeServer server,
  required MemoryStore store,
  FakeDeviceAuth? deviceAuth,
  List<Override> overrides = const [],
}) async {
  await initializeDateFormatting('id_ID');
  final dio = Dio(BaseOptions(baseUrl: 'http://test'))
    ..httpClientAdapter = server;
  await tester.pumpWidget(ProviderScope(
    overrides: [
      ...overrides,
      apiProvider.overrideWithValue(ApiClient(dio: dio)),
      storeProvider.overrideWithValue(store),
      deviceAuthProvider.overrideWithValue(deviceAuth ?? FakeDeviceAuth()),
    ],
    child: const BijakBudgetApp(),
  ));
  await tester.pumpAndSettle();
}

Finder field(String label) => find.widgetWithText(TextField, label);

/// Scrolls [finder] to the middle, clear of the glass header and the dock.
Future<void> centre(WidgetTester tester, Finder finder) =>
    Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
