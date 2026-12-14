import 'package:firebase_auth/firebase_auth.dart';

import '../models/app_user.dart';
import 'firestore_service.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirestoreService _db = FirestoreService();

  /// userChanges signale aussi la mise à jour du prénom après l'inscription.
  Stream<User?> get userChanges => _auth.userChanges();

  Future<void> signIn(String email, String password) async {
    await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<void> register({
    required String nom,
    required String prenom,
    required String email,
    required String password,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user!;
    try {
      await _db.createUser(AppUser(
        id: user.uid,
        nom: nom.trim(),
        prenom: prenom.trim(),
        email: user.email!,
      ));
    } catch (_) {
      // Évite un compte sans profil si l'écriture Firestore échoue.
      await user.delete();
      rethrow;
    }
    await user.updateDisplayName(prenom.trim());
  }

  Future<void> resetPassword(String email) =>
      _auth.sendPasswordResetEmail(email: email.trim());

  Future<void> signOut() => _auth.signOut();

  static String message(Object error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'invalid-email':
          return 'Adresse e-mail invalide.';
        case 'invalid-credential':
        case 'user-not-found':
        case 'wrong-password':
          return 'E-mail ou mot de passe incorrect.';
        case 'email-already-in-use':
          return 'Un compte existe déjà avec cet e-mail.';
        case 'weak-password':
          return 'Mot de passe trop faible.';
        case 'user-disabled':
          return 'Ce compte a été désactivé.';
        case 'too-many-requests':
          return 'Trop de tentatives. Réessayez plus tard.';
        case 'network-request-failed':
          return 'Vérifiez votre connexion Internet.';
      }
    }
    return 'Une erreur est survenue. Réessayez.';
  }
}
