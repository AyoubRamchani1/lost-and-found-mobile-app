import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

/// Catégorie d'objet (collection Firestore « categories »).
class Categorie {
  const Categorie({required this.id, required this.nom});

  final String id;
  final String nom;

  factory Categorie.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) =>
      Categorie(id: doc.id, nom: doc.data()?['nom'] as String? ?? '');
}

/// Catégories proposées tant que l'admin n'en a pas créé dans Firestore.
const defaultCategories = <String, IconData>{
  'Clés': Icons.key_rounded,
  'Téléphone': Icons.smartphone_rounded,
  'Portefeuille': Icons.account_balance_wallet_rounded,
  'Sac': Icons.backpack_rounded,
  'Vêtement': Icons.checkroom_rounded,
  'Électronique': Icons.headphones_rounded,
  'Autre': Icons.category_rounded,
};

IconData categoryIcon(String nom) =>
    defaultCategories[nom] ?? Icons.category_rounded;

String formatDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
