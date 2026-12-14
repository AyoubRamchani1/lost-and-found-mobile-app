import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/annonce.dart';
import '../models/app_user.dart';
import '../models/categorie.dart';
import '../models/commentaire.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection('users');
  CollectionReference<Map<String, dynamic>> get _annonces =>
      _db.collection('annonces');
  CollectionReference<Map<String, dynamic>> get _commentaires =>
      _db.collection('commentaires');
  CollectionReference<Map<String, dynamic>> get _categories =>
      _db.collection('categories');

  // ---------- Utilisateurs ----------
  Future<void> createUser(AppUser user) => _users.doc(user.id).set(user.toMap());

  Future<AppUser?> getUser(String id) async {
    final doc = await _users.doc(id).get();
    return doc.exists ? AppUser.fromDoc(doc) : null;
  }

  Future<void> updateUserNames(String id, String nom, String prenom) =>
      _users.doc(id).update({'nom': nom, 'prenom': prenom});

  Stream<List<AppUser>> allUsers() => _users
      .snapshots()
      .map((s) => s.docs.map(AppUser.fromDoc).toList()
        ..sort((a, b) => a.nom.toLowerCase().compareTo(b.nom.toLowerCase())));

  Future<void> setRole(String id, String role) =>
      _users.doc(id).update({'role': role});

  Future<void> deleteUserProfile(String id) => _users.doc(id).delete();

  // ---------- Annonces ----------
  Stream<List<Annonce>> latestAnnonces({int limit = 5}) => _annonces
      .orderBy('createdAt', descending: true)
      .limit(limit)
      .snapshots()
      .map((s) => s.docs.map(Annonce.fromDoc).toList());

  /// Toutes les annonces (la recherche est filtrée côté application).
  Stream<List<Annonce>> allAnnonces() => _annonces
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map(Annonce.fromDoc).toList());

  Stream<List<Annonce>> annoncesOf(String userId) => _annonces
      .where('ownerId', isEqualTo: userId)
      .snapshots()
      .map((s) => s.docs.map(Annonce.fromDoc).toList()
        ..sort((a, b) => b.date.compareTo(a.date)));

  Stream<Annonce?> annonce(String id) => _annonces
      .doc(id)
      .snapshots()
      .map((d) => d.exists ? Annonce.fromDoc(d) : null);

  Future<void> addAnnonce(Annonce annonce) => _annonces.add(annonce.toMap());

  Future<void> updateAnnonce(Annonce annonce) =>
      _annonces.doc(annonce.id).update(annonce.toUpdateMap());

  Future<void> setStatut(String id, String statut) =>
      _annonces.doc(id).update({'statut': statut});

  Future<void> deleteAnnonce(String id) async {
    await _annonces.doc(id).delete();
    // Nettoyage des commentaires : possible seulement pour les siens ou en admin.
    try {
      final snap = await _commentaires.where('annonceId', isEqualTo: id).get();
      for (final doc in snap.docs) {
        try {
          await doc.reference.delete();
        } catch (_) {}
      }
    } catch (_) {}
  }

  // ---------- Commentaires ----------
  Stream<List<Commentaire>> commentairesOf(String annonceId) => _commentaires
      .where('annonceId', isEqualTo: annonceId)
      .snapshots()
      .map((s) => s.docs.map(Commentaire.fromDoc).toList()
        ..sort((a, b) => a.date.compareTo(b.date)));

  Stream<List<Commentaire>> allCommentaires() => _commentaires
      .orderBy('date', descending: true)
      .snapshots()
      .map((s) => s.docs.map(Commentaire.fromDoc).toList());

  Future<void> addCommentaire(Commentaire c) => _commentaires.add(c.toMap());

  Future<void> deleteCommentaire(String id) => _commentaires.doc(id).delete();

  // ---------- Catégories ----------
  Stream<List<Categorie>> categories() => _categories
      .snapshots()
      .map((s) => s.docs.map(Categorie.fromDoc).toList()
        ..sort((a, b) => a.nom.compareTo(b.nom)));

  Future<void> addCategorie(String nom) => _categories.add({'nom': nom});

  Future<void> deleteCategorie(String id) => _categories.doc(id).delete();

  Future<void> seedCategories() async {
    final batch = _db.batch();
    for (final nom in defaultCategories.keys) {
      batch.set(_categories.doc(), {'nom': nom});
    }
    await batch.commit();
  }
}
