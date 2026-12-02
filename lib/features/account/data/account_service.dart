import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kolo/core/providers.dart';

/// What happened when the person chose "Continue with Google".
enum GoogleSignInResult {
  /// This device's account is now linked to Google. Same data, now
  /// recoverable on any device.
  linked,

  /// That Google account already had Kolo data, so the app switched to it.
  switched,

  /// The person closed the Google window.
  cancelled,

  /// Something else went wrong (network, provider switched off).
  failed,
}

@immutable
class AccountState {
  const AccountState({
    required this.available,
    this.email,
    this.isGoogle = false,
  });

  /// False when Firebase isn't running (tests, or offline at launch).
  final bool available;
  final String? email;
  final bool isGoogle;
}

/// Wraps Firebase Auth for the account section in Settings.
///
/// Every install starts on an anonymous account. Signing in with Google
/// *links* that account (same uid, so nothing moves); if the Google account
/// is already linked to another Kolo account, the app switches to it.
class AccountService {
  AccountService(this._auth);
  final FirebaseAuth _auth;

  static AccountState stateOf(User? user) => AccountState(
    available: true,
    email: user?.email,
    isGoogle:
        user?.providerData.any((p) => p.providerId == 'google.com') ?? false,
  );

  Stream<AccountState> watch() => _auth.userChanges().map(stateOf);

  Future<GoogleSignInResult> continueWithGoogle() async {
    final provider = GoogleAuthProvider()
      ..setCustomParameters({'prompt': 'select_account'});
    final user = _auth.currentUser;
    try {
      if (user == null) {
        kIsWeb
            ? await _auth.signInWithPopup(provider)
            : await _auth.signInWithProvider(provider);
        return GoogleSignInResult.switched;
      }
      kIsWeb
          ? await user.linkWithPopup(provider)
          : await user.linkWithProvider(provider);
      return GoogleSignInResult.linked;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'credential-already-in-use' && e.credential != null) {
        // This Google account already has Kolo data: use it. Whatever was
        // on this device's anonymous account stays there, untouched.
        await _auth.signInWithCredential(e.credential!);
        return GoogleSignInResult.switched;
      }
      if (const {
        'popup-closed-by-user',
        'cancelled-popup-request',
        'web-context-canceled',
        'web-context-cancelled',
        'canceled',
        'user-cancelled',
      }.contains(e.code)) {
        return GoogleSignInResult.cancelled;
      }
      return GoogleSignInResult.failed;
    } catch (_) {
      return GoogleSignInResult.failed;
    }
  }

  /// Signs out. The next load starts a fresh anonymous account on this
  /// device; the Google account's data stays in the cloud.
  Future<void> signOut() => _auth.signOut();
}

final accountServiceProvider = Provider<AccountService?>((ref) {
  if (!ref.watch(firebaseReadyProvider)) return null;
  return AccountService(FirebaseAuth.instance);
});

final accountStateProvider = StreamProvider<AccountState>((ref) {
  final service = ref.watch(accountServiceProvider);
  if (service == null) {
    return Stream.value(const AccountState(available: false));
  }
  return service.watch();
});
