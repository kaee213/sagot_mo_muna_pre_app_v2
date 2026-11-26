import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthResult {
  final String uid;
  final String displayName;
  final String email;
  final String provider;

  const AuthResult({
    required this.uid,
    required this.displayName,
    required this.email,
    required this.provider,
  });
}

abstract class AuthService {
  Future<AuthResult> signInWithGoogle();
  Future<AuthResult> signInWithFacebook();
  Future<void> signOut();
}

/// Used while Firebase config is still a placeholder.
class MockAuthService implements AuthService {
  @override
  Future<AuthResult> signInWithGoogle() async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    return const AuthResult(
      uid: 'me',
      displayName: 'Ced',
      email: 'ced@example.com',
      provider: 'google',
    );
  }

  @override
  Future<AuthResult> signInWithFacebook() async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    return const AuthResult(
      uid: 'me',
      displayName: 'Ced',
      email: 'ced@example.com',
      provider: 'facebook',
    );
  }

  @override
  Future<void> signOut() async {}
}

/// Ready for real Firebase once provider keys are configured.
class FirebaseAuthService implements AuthService {
  final FirebaseAuth _auth;
  final GoogleSignIn _googleSignIn;
  final FacebookAuth _facebook;

  bool _googleInitialized = false;

  FirebaseAuthService({
    FirebaseAuth? auth,
    GoogleSignIn? googleSignIn,
    FacebookAuth? facebook,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _googleSignIn = googleSignIn ?? GoogleSignIn.instance,
        _facebook = facebook ?? FacebookAuth.instance;

  @override
  Future<AuthResult> signInWithGoogle() async {
    if (!_googleInitialized) {
      await _googleSignIn.initialize();
      _googleInitialized = true;
    }
    final account = await _googleSignIn.authenticate();
    final credential = GoogleAuthProvider.credential(
      idToken: account.authentication.idToken,
    );
    final userCredential = await _auth.signInWithCredential(credential);
    return _toResult(userCredential.user!, 'google');
  }

  @override
  Future<AuthResult> signInWithFacebook() async {
    final result = await _facebook.login();
    if (result.status != LoginStatus.success) {
      throw Exception('Facebook sign-in cancelled');
    }
    final credential = FacebookAuthProvider.credential(
      result.accessToken!.tokenString,
    );
    final userCredential = await _auth.signInWithCredential(credential);
    return _toResult(userCredential.user!, 'facebook');
  }

  @override
  Future<void> signOut() async {
    await _auth.signOut();
    if (_googleInitialized) {
      await _googleSignIn.signOut();
    }
    await _facebook.logOut();
  }

  AuthResult _toResult(User user, String provider) {
    return AuthResult(
      uid: user.uid,
      displayName: user.displayName ?? 'Friend',
      email: user.email ?? '',
      provider: provider,
    );
  }
}
