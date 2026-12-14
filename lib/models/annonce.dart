import 'package:cloud_firestore/cloud_firestore.dart';

class Annonce {
  const Annonce({
    required this.id,
    required this.ownerId,
    required this.titre,
    required this.description,
    required this.categorie,
    required this.type,
    required this.photoUrl,
    required this.date,
    required this.lieu,
    required this.statut,
    this.latitude,
    this.longitude,
  });

  final String id;
  final String ownerId;
  final String titre;
  final String description;
  final String categorie;
  final String type; // 'perdu' ou 'trouve'
  final String photoUrl;
  final DateTime date;
  final String lieu;
  final String statut; // 'perdu', 'trouve' ou 'recupere'
  final double? latitude; // position sur la carte (facultative)
  final double? longitude;

  /// createdAt est rempli par le serveur : il sert à trier les annonces.
  Map<String, dynamic> toMap() => {
        'ownerId': ownerId,
        'titre': titre,
        'description': description,
        'categorie': categorie,
        'type': type,
        'photoUrl': photoUrl,
        'date': Timestamp.fromDate(date),
        'lieu': lieu,
        'statut': statut,
        if (latitude != null && longitude != null) ...{
          'latitude': latitude,
          'longitude': longitude,
        },
        'createdAt': FieldValue.serverTimestamp(),
      };

  /// Champs modifiables d'une annonce existante (ownerId et createdAt restent).
  Map<String, dynamic> toUpdateMap() => {
        'titre': titre,
        'description': description,
        'categorie': categorie,
        'type': type,
        'photoUrl': photoUrl,
        'date': Timestamp.fromDate(date),
        'lieu': lieu,
        'statut': statut,
        // Position retirée par l'utilisateur : on supprime les champs.
        'latitude': latitude ?? FieldValue.delete(),
        'longitude': longitude ?? FieldValue.delete(),
      };

  factory Annonce.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    String text(String key) => data[key] as String? ?? '';
    return Annonce(
      id: doc.id,
      ownerId: text('ownerId'),
      titre: text('titre'),
      description: text('description'),
      categorie: text('categorie'),
      type: text('type'),
      photoUrl: text('photoUrl'),
      date: (data['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      lieu: text('lieu'),
      statut: text('statut'),
      latitude: (data['latitude'] as num?)?.toDouble(),
      longitude: (data['longitude'] as num?)?.toDouble(),
    );
  }
}
