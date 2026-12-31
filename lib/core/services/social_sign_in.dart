import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Gets an identity token from a provider. Returns null if the user backs out.
class SocialSignIn {
  static const _serverClientId =
      '403582980540-dk2hg74ssg37v2lkln990q0623qss2ho.apps.googleusercontent.com';

  GoogleSignIn _google() => GoogleSignIn(serverClientId: _serverClientId);

  /// A Google token on phones. Browsers go through Firebase, whose token the
  /// API checks on a different route.
  Future<String?> googleIdToken() async {
    if (kIsWeb) return _firebaseToken(GoogleAuthProvider());
    // Google Play services can remember an account, even from an earlier
    // install, and would use it without showing the chooser.
    await _google().signOut();
    final account = await _google().signIn();
    if (account == null) return null;
    final token = (await account.authentication).idToken;
    if (token == null) throw Exception('Google tidak memberikan token');
    return token;
  }

  Future<String?> yahooIdToken() => _firebaseToken(OAuthProvider('yahoo.com'));

  Future<String?> _firebaseToken(AuthProvider provider) async {
    try {
      final credential = kIsWeb
          ? await FirebaseAuth.instance.signInWithPopup(provider)
          : await FirebaseAuth.instance.signInWithProvider(provider);
      final token = await credential.user?.getIdToken();
      // The app's own session comes from the API, so Firebase's is not kept.
      await FirebaseAuth.instance.signOut();
      return token;
    } on FirebaseAuthException catch (e) {
      if (const {'web-context-canceled', 'popup-closed-by-user', 'canceled'}
          .contains(e.code)) {
        return null;
      }
      rethrow;
    }
  }
}
