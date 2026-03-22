import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/providers/firebase_providers.dart';
import '../../shared/services/auth_service.dart';

final authProvider = Provider<AuthNotifier>((ref) {
  return AuthNotifier(ref.watch(authServiceProvider));
});

final isAuthenticatedProvider = Provider<bool>((ref) {
  final authState = ref.watch(authStateProvider);
  return authState.valueOrNull != null;
});

final authLoadingProvider = StateProvider<bool>((ref) => false);

class AuthNotifier {
  final AuthService _authService;

  AuthNotifier(this._authService);

  User? get currentUser => _authService.currentUser;

  Future<User?> signInWithGoogle() async {
    return _authService.signInWithGoogle();
  }

  Future<void> signInWithPhone({
    required String phoneNumber,
    required void Function(String verificationId, int? resendToken) codeSent,
    required void Function(String verificationId) codeAutoRetrievalTimeout,
  }) async {
    return _authService.signInWithPhone(
      phoneNumber: phoneNumber,
      codeSent: codeSent,
      codeAutoRetrievalTimeout: codeAutoRetrievalTimeout,
    );
  }

  Future<User?> verifyPhoneCode({
    required String verificationId,
    required String smsCode,
  }) async {
    return _authService.verifyPhoneCode(
      verificationId: verificationId,
      smsCode: smsCode,
    );
  }

  Future<void> signOut() async {
    return _authService.signOut();
  }
}
