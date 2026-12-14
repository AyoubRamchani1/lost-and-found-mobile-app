import 'package:cloud_firestore/cloud_firestore.dart';

/// Profil utilisateur (le mot de passe est géré par Firebase Authentication).
class AppUser {
  const AppUser({
    required this.id,
    required this.nom,
    required this.prenom,
    required this.email,
    this.role = 'user',
  });

  final String id;
  final String nom;
  final String prenom;
  final String email;
  final String role; // 'user' ou 'admin'

  bool get isAdmin => role == 'admin';

  Map<String, dynamic> toMap() => {
        'nom': nom,
        'prenom': prenom,
        'email': email,
        'role': role,
      };

  factory AppUser.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return AppUser(
      id: doc.id,
      nom: data['nom'] as String? ?? '',
      prenom: data['prenom'] as String? ?? '',
      email: data['email'] as String? ?? '',
      role: data['role'] as String? ?? 'user',
    );
  }
}
