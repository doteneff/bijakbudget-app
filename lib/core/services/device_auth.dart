import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';

/// Fingerprint or face check used to unlock an already signed-in app.
class DeviceAuth {
  final _auth = LocalAuthentication();

  Future<bool> isAvailable() async {
    if (kIsWeb) return false;
    try {
      return await _auth.canCheckBiometrics &&
          (await _auth.getAvailableBiometrics()).isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// The device PIN is accepted too, so a failing sensor cannot lock the owner out.
  Future<bool> confirm(String reason) async {
    try {
      return await _auth.authenticate(
          localizedReason: reason, persistAcrossBackgrounding: true);
    } catch (_) {
      return false;
    }
  }
}
