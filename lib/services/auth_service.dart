import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class AuthService {
  AuthService._();

  static FirebaseAuth get _auth => FirebaseAuth.instance;

  static Future<void> signIn(String email, String password) =>
      _auth.signInWithEmailAndPassword(email: email, password: password);

  static Future<void> register(String email, String password) =>
      _auth.createUserWithEmailAndPassword(email: email, password: password);

  static Future<void> signInWithGoogle() async {
    final provider = GoogleAuthProvider();
    if (kIsWeb) {
      await _auth.signInWithPopup(provider);
    } else {
      await _auth.signInWithProvider(provider);
    }
  }

  static Future<void> sendPasswordReset(String email) =>
      _auth.sendPasswordResetEmail(email: email);

  static Future<void> reauthenticate({String? password}) async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('There is no signed-in user.');
    if (user.providerData.any((provider) => provider.providerId == 'password')) {
      final email = user.email;
      if (email == null || password == null || password.isEmpty) {
        throw StateError('A password is required to reauthenticate.');
      }
      final credential = EmailAuthProvider.credential(
        email: email,
        password: password,
      );
      await user.reauthenticateWithCredential(credential);
      return;
    }

    final googleProvider = GoogleAuthProvider();
    if (kIsWeb) {
      await user.reauthenticateWithPopup(googleProvider);
    } else {
      await user.reauthenticateWithProvider(googleProvider);
    }
  }

  static Future<void> deleteAccount() async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('There is no signed-in user.');
    await user.delete();
  }

  static Future<void> signOut() => _auth.signOut();
}
