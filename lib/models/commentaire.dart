import 'package:cloud_firestore/cloud_firestore.dart';

class Commentaire {
  const Commentaire({
    required this.id,
    required this.contenu,
    required this.date,
    required this.userId,
    required this.auteur,
    required this.annonceId,
  });

  final String id;
  final String contenu;
  final DateTime date;
  final String userId;
  final String auteur; // prénom affiché sous le commentaire
  final String annonceId;

  Map<String, dynamic> toMap() => {
        'contenu': contenu,
        'date': FieldValue.serverTimestamp(),
        'userId': userId,
        'auteur': auteur,
        'annonceId': annonceId,
      };

  factory Commentaire.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    String text(String key) => data[key] as String? ?? '';
    return Commentaire(
      id: doc.id,
      contenu: text('contenu'),
      date: (data['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      userId: text('userId'),
      auteur: text('auteur'),
      annonceId: text('annonceId'),
    );
  }
}
