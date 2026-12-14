import 'package:flutter/material.dart';

import '../models/annonce.dart';
import '../models/categorie.dart';
import '../screens/annonce_detail_screen.dart';
import '../theme/app_theme.dart';

/// Pastille de statut : Perdu / Trouvé / Récupéré.
class StatutTag extends StatelessWidget {
  const StatutTag(this.annonce, {super.key});

  final Annonce annonce;

  @override
  Widget build(BuildContext context) {
    final String label;
    final Color bg;
    final Color fg;
    if (annonce.statut == 'recupere') {
      label = 'Récupéré';
      bg = AppColors.sun.withAlpha(70);
      fg = const Color(0xFF7A5200);
    } else if (annonce.type == 'perdu') {
      label = 'Perdu';
      bg = AppColors.lost.withAlpha(36);
      fg = AppColors.lostDark;
    } else {
      label = 'Trouvé';
      bg = AppColors.found.withAlpha(36);
      fg = AppColors.foundDark;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(
        label,
        style: TextStyle(color: fg, fontWeight: FontWeight.w900, fontSize: 13),
      ),
    );
  }
}

class AnnonceCard extends StatelessWidget {
  const AnnonceCard(this.annonce, {super.key});

  final Annonce annonce;

  @override
  Widget build(BuildContext context) {
    final placeholder = ColoredBox(
      color: AppColors.skyPale,
      child: Icon(categoryIcon(annonce.categorie), color: AppColors.skyDeep),
    );
    return GestureDetector(
      onTap: () => Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => AnnonceDetailScreen(annonce: annonce))),
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(26),
          boxShadow: AppColors.softShadow,
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: SizedBox(
                width: 70,
                height: 70,
                child: annonce.photoUrl.isEmpty
                    ? placeholder
                    : Image.network(
                        annonce.photoUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => placeholder,
                      ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    annonce.titre,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.place_rounded,
                          size: 16, color: AppColors.sky),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          '${annonce.lieu} · ${formatDate(annonce.date)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Color(0xFF51708A)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            StatutTag(annonce),
          ],
        ),
      ),
    );
  }
}

/// Encadré d'information (liste vide, erreur…).
class InfoBox extends StatelessWidget {
  const InfoBox(this.text, {super.key, this.icon = Icons.cloud_queue_rounded});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: AppColors.softShadow,
      ),
      child: Column(
        children: [
          Icon(icon, size: 44, color: AppColors.sky),
          const SizedBox(height: 10),
          Text(text, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
