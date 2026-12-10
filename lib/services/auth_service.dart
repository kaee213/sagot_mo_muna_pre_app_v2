import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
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
  Future<void> signOut();
}

class FirebaseAuthService implements AuthService {
  final FirebaseAuth _auth;
  final GoogleSignIn _googleSignIn;

  bool _googleInitialized = false;

  FirebaseAuthService({
    FirebaseAuth? auth,
    GoogleSignIn? googleSignIn,
  }) : _auth = auth ?? FirebaseAuth.instance,
       _googleSignIn = googleSignIn ?? GoogleSignIn.instance;

  @override
  Future<AuthResult> signInWithGoogle() async {
    if (kIsWeb) {
      final userCredential = await _auth.signInWithPopup(GoogleAuthProvider());
      return _toResult(userCredential.user!, 'google');
    }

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
  Future<void> signOut() async {
    await _auth.signOut();
    if (!kIsWeb && _googleInitialized) {
      await _googleSignIn.signOut();
    }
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
