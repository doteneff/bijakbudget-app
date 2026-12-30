import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../services/device_auth.dart';
import '../services/local_store.dart';
import '../services/social_sign_in.dart';

final apiProvider = Provider((ref) => ApiClient());
final storeProvider = Provider<LocalStore>((ref) => SecureStore());
final deviceAuthProvider = Provider((ref) => DeviceAuth());
final socialProvider = Provider((ref) => SocialSignIn());

enum SessionStatus { loading, offline, signedOut, secondFactor, signedIn }

class Session {
  final SessionStatus status;
  final AppUser? user;
  final String? mfaToken;
  final bool locked, biometric;

  const Session(this.status,
      {this.user, this.mfaToken, this.locked = false, this.biometric = false});

  Session copyWith({AppUser? user, bool? locked, bool? biometric}) =>
      Session(status,
          user: user ?? this.user,
          mfaToken: mfaToken,
          locked: locked ?? this.locked,
          biometric: biometric ?? this.biometric);
}

final sessionProvider =
    NotifierProvider<SessionNotifier, Session>(SessionNotifier.new);

class SessionNotifier extends Notifier<Session> {
  static const _tokenKey = 'session_token';
  static const _biometricKey = 'biometric_lock';

  ApiClient get _api => ref.read(apiProvider);
  LocalStore get _store => ref.read(storeProvider);

  @override
  Session build() {
    ref.read(apiProvider).onUnauthorized = signOut;
    Future.microtask(restore);
    return const Session(SessionStatus.loading);
  }

  /// Resumes the stored session at start-up, and retries after being offline.
  Future<void> restore() async {
    state = const Session(SessionStatus.loading);
    final token = await _store.read(_tokenKey);
    if (token == null) {
      state = const Session(SessionStatus.signedOut);
      return;
    }
    _api.token = token;
    final biometric = await _store.read(_biometricKey) == 'true';
    try {
      final user = await _api.me();
      state = Session(SessionStatus.signedIn,
          user: user, biometric: biometric, locked: biometric);
    } on ApiException catch (e) {
      if (e.status == 401) {
        await signOut();
      } else {
        state = const Session(SessionStatus.offline);
      }
    }
  }

  /// Applies a sign-in reply: either a session or a request for a second factor.
  Future<void> _accept(Json res) async {
    if (res['mfaRequired'] == true) {
      state = Session(SessionStatus.secondFactor,
          mfaToken: res['mfaToken'] as String);
      return;
    }
    final token = res['token'] as String;
    _api.token = token;
    await _store.write(_tokenKey, token);
    final user = AppUser.fromJson(res['user'] as Json);
    final biometric = await _store.read(_biometricKey) == 'true';
    state = Session(SessionStatus.signedIn, user: user, biometric: biometric);
  }

  Future<void> login(String email, String password) async =>
      _accept(await _api.auth('login', {'email': email, 'password': password}));

  Future<void> register(String name, String email, String password) async =>
      _accept(await _api.auth(
          'register', {'name': name, 'email': email, 'password': password}));

  Future<void> verifyEmailCode(String email, String code) async =>
      _accept(await _api.auth('otp/verify', {'email': email, 'code': code}));

  Future<void> resetPassword(
          String email, String code, String password) async =>
      _accept(await _api.auth('password/reset',
          {'email': email, 'code': code, 'password': password}));

  Future<void> verifySecondFactor(String code) async => _accept(await _api
      .auth('2fa/verify', {'mfaToken': state.mfaToken, 'code': code}));

  Future<void> loginWithGoogle() async {
    final token = await ref.read(socialProvider).googleIdToken();
    if (token != null) {
      await _accept(
          await _api.auth(kIsWeb ? 'firebase' : 'google', {'idToken': token}));
    }
  }

  Future<void> loginWithYahoo() async {
    final token = await ref.read(socialProvider).yahooIdToken();
    if (token != null) {
      await _accept(await _api.auth('firebase', {'idToken': token}));
    }
  }

  void cancelSecondFactor() => state = const Session(SessionStatus.signedOut);

  /// Stores the replacement token the server issues after a security change.
  Future<void> replaceSession(Json res) => _accept(res);

  void updateUser(AppUser user) {
    // A reply that arrives after signing out must not bring the user back.
    if (state.status == SessionStatus.signedIn) {
      state = state.copyWith(user: user);
    }
  }

  Future<void> refreshUser() async => updateUser(await _api.me());

  /// Turning the lock on or off requires passing the check first.
  Future<bool> setBiometric(bool enabled) async {
    final ok = await ref.read(deviceAuthProvider).confirm(
        enabled ? 'Aktifkan kunci biometrik' : 'Matikan kunci biometrik');
    if (!ok) return false;
    await _store.write(_biometricKey, enabled ? 'true' : null);
    state = state.copyWith(biometric: enabled);
    return true;
  }

  void lock() {
    if (state.status == SessionStatus.signedIn && state.biometric) {
      state = state.copyWith(locked: true);
    }
  }

  Future<void> unlock() async {
    if (await ref.read(deviceAuthProvider).confirm('Buka BijakBudget')) {
      state = state.copyWith(locked: false);
    }
  }

  Future<void> signOut() async {
    _api.token = null;
    // The lock preference belongs to the account that set it.
    await _store.write(_tokenKey, null);
    await _store.write(_biometricKey, null);
    state = const Session(SessionStatus.signedOut);
  }
}
