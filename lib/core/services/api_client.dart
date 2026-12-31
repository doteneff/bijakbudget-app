import 'dart:typed_data';

import 'package:dio/dio.dart';
import '../format.dart';
import '../models/models.dart';

/// A request that failed, with a message that can be shown to the user.
class ApiException implements Exception {
  final String message;
  final int? status;
  const ApiException(this.message, [this.status]);

  @override
  String toString() => message;
}

class ApiClient {
  /// Override per environment: flutter run --dart-define=API_URL=http://10.0.2.2:8080
  static const baseUrl = String.fromEnvironment('API_URL',
      defaultValue: 'http://192.168.18.69:8080');

  final Dio _dio;
  String? token;

  /// Called when the server rejects the current session.
  void Function()? onUnauthorized;

  ApiClient({Dio? dio})
      : _dio = dio ??
            Dio(BaseOptions(
              baseUrl: baseUrl,
              connectTimeout: const Duration(seconds: 20),
              // Free hosting sleeps when idle and needs about a minute to wake.
              receiveTimeout: const Duration(seconds: 90),
              sendTimeout: const Duration(seconds: 30),
            ));

  Future<dynamic> _send(String method, String path,
      {Object? body,
      Map<String, String>? query,
      ResponseType responseType = ResponseType.json}) async {
    final sentToken = token;
    try {
      final res = await _dio.request<dynamic>(
        '/api/v1$path',
        data: body,
        queryParameters: query,
        options: Options(method: method, responseType: responseType, headers: {
          if (sentToken != null) 'Authorization': 'Bearer $sentToken',
        }),
      );
      return res.data;
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      // A late reply for a token that has since been replaced must not end the new session.
      if (status == 401 &&
          sentToken != null &&
          sentToken == token &&
          !path.startsWith('/auth/')) {
        onUnauthorized?.call();
      }
      final data = e.response?.data;
      throw ApiException(
        data is Map && data['error'] is String
            ? data['error'] as String
            : 'Tidak bisa terhubung ke server. Periksa koneksi kamu.',
        status,
      );
    }
  }

  // ── Sign in ────────────────────────────────────────────────────────────
  Future<Json> auth(String path, Json body) async =>
      await _send('POST', '/auth/$path', body: body) as Json;

  Future<void> requestRegisterCode(String email) =>
      _send('POST', '/auth/register/code', body: {'email': email});

  Future<void> requestEmailCode(String email) =>
      _send('POST', '/auth/otp/request', body: {'email': email});

  // ── Account ────────────────────────────────────────────────────────────
  Future<AppUser> me() async =>
      AppUser.fromJson(await _send('GET', '/me') as Json);

  Future<AppUser> updateProfile(Json body) async =>
      AppUser.fromJson(await _send('PUT', '/me', body: body) as Json);

  Future<AppUser> uploadAvatar(List<int> bytes, String filename) async {
    final form = FormData.fromMap(
        {'avatar': MultipartFile.fromBytes(bytes, filename: filename)});
    return AppUser.fromJson(
        await _send('POST', '/me/avatar', body: form) as Json);
  }

  Future<AppUser> deleteAvatar() async =>
      AppUser.fromJson(await _send('DELETE', '/me/avatar') as Json);

  Future<Json> setPassword(String current, String next) async =>
      await _send('PUT', '/me/password',
          body: {'currentPassword': current, 'newPassword': next}) as Json;

  Future<Json> setupTotp() async =>
      await _send('POST', '/me/2fa/setup') as Json;
  Future<Json> enableTotp(String code) async =>
      await _send('POST', '/me/2fa/enable', body: {'code': code}) as Json;
  Future<Json> disableTotp(String code) async =>
      await _send('POST', '/me/2fa/disable', body: {'code': code}) as Json;

  // ── Family ─────────────────────────────────────────────────────────────
  Future<FamilyGroup?> _family(String method, String path, [Json? body]) async {
    final res = await _send(method, path, body: body) as Json;
    final family = res['family'];
    return family == null ? null : FamilyGroup.fromJson(family as Json);
  }

  Future<FamilyGroup?> family() => _family('GET', '/family');
  Future<FamilyGroup?> createFamily(String name) =>
      _family('POST', '/family', {'name': name});
  Future<FamilyGroup?> joinFamily(String code) =>
      _family('POST', '/family/join', {'code': code});
  Future<void> leaveFamily() => _send('POST', '/family/leave');
  Future<FamilyGroup?> rotateInviteCode() =>
      _family('POST', '/family/invite-code');
  Future<FamilyGroup?> removeMember(String id) =>
      _family('DELETE', '/family/members/$id');

  // ── Books (scope is "personal" or "family") ────────────────────────────
  Future<List<T>> _list<T>(
      String path, Map<String, String> query, T Function(Json) parse) async {
    final res = await _send('GET', path, query: query) as List;
    return res.map((e) => parse(e as Json)).toList();
  }

  Future<Summary> summary(String scope, String date) async => Summary.fromJson(
      await _send('GET', '/summary', query: {'scope': scope, 'date': date})
          as Json);

  Future<void> setBudget(String scope, String month, double amount) =>
      _send('PUT', '/budgets/$month',
          body: {'amount': amount}, query: {'scope': scope});

  Future<List<Txn>> transactions(String scope, String from, String to) => _list(
      '/transactions', {'scope': scope, 'from': from, 'to': to}, Txn.fromJson);

  Future<List<Category>> categories(String scope) =>
      _list('/categories', {'scope': scope}, Category.fromJson);

  Future<List<Asset>> assets(String scope) =>
      _list('/assets', {'scope': scope}, Asset.fromJson);

  Future<List<Bill>> bills(String scope) =>
      _list('/bills', {'scope': scope}, Bill.fromJson);

  /// Records [bill] as an expense. Fails with 409 if this due date was already paid.
  Future<void> payBill(String scope, Bill bill,
          {required double amount,
          required DateTime date,
          required String? assetId}) =>
      _send('POST', '/bills/${bill.id}/pay', query: {
        'scope': scope
      }, body: {
        'dueDate': apiDate(bill.nextDue),
        'amount': amount,
        'date': apiDate(date),
        'assetId': assetId,
      });

  /// Creates when [id] is null, otherwise updates. [kind] is the collection name.
  /// Returns the id of the saved item.
  Future<String?> save(String kind, String scope, Json body,
      {String? id}) async {
    final saved = await _send(
        id == null ? 'POST' : 'PUT', id == null ? '/$kind' : '/$kind/$id',
        body: body, query: {'scope': scope});
    return id ?? (saved is Map ? saved['id'] as String? : null);
  }

  Future<Uint8List> receipt(String scope, String id) async =>
      Uint8List.fromList(await _send('GET', '/transactions/$id/receipt',
          query: {'scope': scope},
          responseType: ResponseType.bytes) as List<int>);

  Future<void> uploadReceipt(
          String scope, String id, List<int> bytes, String filename) =>
      _send('POST', '/transactions/$id/receipt',
          query: {'scope': scope},
          body: FormData.fromMap(
              {'receipt': MultipartFile.fromBytes(bytes, filename: filename)}));

  Future<void> deleteReceipt(String scope, String id) =>
      _send('DELETE', '/transactions/$id/receipt', query: {'scope': scope});

  Future<void> delete(String kind, String scope, String id) =>
      _send('DELETE', '/$kind/$id', query: {'scope': scope});
}
