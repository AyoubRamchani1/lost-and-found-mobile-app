import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../models/annonce.dart';
import '../models/categorie.dart';
import '../models/commentaire.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';
import '../widgets/annonce_card.dart';
import '../widgets/app_fields.dart';
import '../widgets/sky_decor.dart';
import 'add_annonce_screen.dart';
import 'login_screen.dart';

class AnnonceDetailScreen extends StatefulWidget {
  const AnnonceDetailScreen({super.key, required this.annonce});

  final Annonce annonce;

  @override
  State<AnnonceDetailScreen> createState() => _AnnonceDetailScreenState();
}

class _AnnonceDetailScreenState extends State<AnnonceDetailScreen> {
  final _db = FirestoreService();
  late final Stream<Annonce?> _stream = _db.annonce(widget.annonce.id);
  late final Stream<List<Commentaire>> _comments =
      _db.commentairesOf(widget.annonce.id);
  final _comment = TextEditingController();
  bool _isAdmin = false;
  bool _sending = false;

  User? get _me => FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    super.initState();
    final me = _me;
    if (me != null) {
      _db.getUser(me.uid).then((u) {
        if (mounted) setState(() => _isAdmin = u?.isAdmin ?? false);
      }).catchError((_) {});
    }
  }

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _delete(Annonce a) async {
    final ok = await confirmDialog(
      context,
      title: 'Supprimer l\'annonce ?',
      message: 'Cette action est définitive.',
    );
    if (!ok) return;
    try {
      await _db.deleteAnnonce(a.id);
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) showMessage(context, 'Suppression impossible.');
    }
  }

  Future<void> _send() async {
    final me = _me;
    final text = _comment.text.trim();
    if (me == null || text.isEmpty) return;
    setState(() => _sending = true);
    try {
      await _db.addCommentaire(Commentaire(
        id: '',
        contenu: text,
        date: DateTime.now(),
        userId: me.uid,
        auteur: me.displayName ?? 'Utilisateur',
        annonceId: widget.annonce.id,
      ));
      _comment.clear();
    } catch (_) {
      if (mounted) showMessage(context, 'Commentaire non envoyé.');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _deleteComment(Commentaire c) async {
    final ok = await confirmDialog(
      context,
      title: 'Supprimer le commentaire ?',
      message: 'Cette action est définitive.',
    );
    if (!ok) return;
    try {
      await _db.deleteCommentaire(c.id);
    } catch (_) {
      if (mounted) showMessage(context, 'Suppression impossible.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Annonce?>(
      stream: _stream,
      initialData: widget.annonce,
      builder: (context, snap) {
        final a = snap.data;
        if (a == null) {
          return Scaffold(
            appBar: AppBar(backgroundColor: Colors.transparent),
            body: const Padding(
              padding: EdgeInsets.all(24),
              child: InfoBox('Cette annonce a été supprimée.'),
            ),
          );
        }
        final isOwner = _me?.uid == a.ownerId;
        final canManage = isOwner || _isAdmin;
        return Scaffold(
          body: ListView(
            padding: EdgeInsets.zero,
            children: [
              SkyHeader(
                title: a.titre,
                eyebrow: Align(
                    alignment: Alignment.centerLeft, child: StatutTag(a)),
                trailing: canManage
                    ? PopupMenuButton<String>(
                        icon: const Icon(Icons.more_vert_rounded,
                            color: AppColors.ink),
                        onSelected: (v) {
                          if (v == 'edit') {
                            Navigator.of(context).push(MaterialPageRoute(
                                builder: (_) => AddAnnonceScreen(annonce: a)));
                          } else {
                            _delete(a);
                          }
                        },
                        itemBuilder: (_) => [
                          if (isOwner)
                            const PopupMenuItem(
                                value: 'edit', child: Text('Modifier')),
                          const PopupMenuItem(
                              value: 'delete', child: Text('Supprimer')),
                        ],
                      )
                    : null,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (a.photoUrl.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(26),
                          child: Image.network(
                            a.photoUrl,
                            height: 220,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                const SizedBox.shrink(),
                          ),
                        ),
                      ),
                    _InfoTile(Icons.place_rounded, 'Lieu', a.lieu),
                    _InfoTile(Icons.event_rounded, 'Date', formatDate(a.date)),
                    _InfoTile(
                      categoryIcon(a.categorie),
                      'Catégorie',
                      a.categorie.isEmpty ? 'Autre' : a.categorie,
                    ),
                    if (a.latitude != null && a.longitude != null)
                      _MapCard(LatLng(a.latitude!, a.longitude!)),
                    if (a.description.isNotEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(26),
                          boxShadow: AppColors.softShadow,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Description',
                                style: TextStyle(
                                    fontWeight: FontWeight.w900, fontSize: 16)),
                            const SizedBox(height: 8),
                            Text(a.description,
                                style: const TextStyle(height: 1.45)),
                          ],
                        ),
                      ),
                    if (isOwner) ...[
                      const SizedBox(height: 22),
                      const Text('Statut de l\'objet',
                          style: TextStyle(
                              fontWeight: FontWeight.w900, fontSize: 18)),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final s in [
                            (a.type, a.type == 'perdu' ? 'Perdu' : 'Trouvé'),
                            ('recupere', 'Récupéré'),
                          ])
                            ChoiceChip(
                              label: Text(s.$2),
                              selected: a.statut == s.$1,
                              showCheckmark: false,
                              selectedColor: AppColors.skyDeep,
                              backgroundColor: Colors.white,
                              side:
                                  const BorderSide(color: AppColors.skyLight),
                              shape: const StadiumBorder(),
                              labelStyle: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: a.statut == s.$1
                                    ? Colors.white
                                    : AppColors.skyDeep,
                              ),
                              onSelected: (_) async {
                                try {
                                  await _db.setStatut(a.id, s.$1);
                                } catch (_) {
                                  if (context.mounted) {
                                    showMessage(
                                        context, 'Mise à jour impossible.');
                                  }
                                }
                              },
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 26),
                    _commentsSection(),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _commentsSection() {
    final me = _me;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 6,
              height: 24,
              decoration: BoxDecoration(
                color: AppColors.sun,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(width: 10),
            const Text('Commentaires',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
          ],
        ),
        const SizedBox(height: 12),
        StreamBuilder<List<Commentaire>>(
          stream: _comments,
          builder: (context, snap) {
            if (snap.hasError) {
              return const InfoBox('Commentaires indisponibles.');
            }
            final items = snap.data ?? const <Commentaire>[];
            if (snap.hasData && items.isEmpty) {
              return const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: Text('Aucun commentaire. Posez une question !'),
              );
            }
            return Column(
              children: [
                for (final c in items)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: AppColors.softShadow,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          backgroundColor: AppColors.skyPale,
                          foregroundColor: AppColors.skyDeep,
                          child: Text(c.auteur.isEmpty
                              ? '?'
                              : c.auteur[0].toUpperCase()),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${c.auteur} · ${formatDate(c.date)}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800, fontSize: 13),
                              ),
                              const SizedBox(height: 4),
                              Text(c.contenu),
                            ],
                          ),
                        ),
                        if (me?.uid == c.userId || _isAdmin)
                          GestureDetector(
                            onTap: () => _deleteComment(c),
                            child: const Padding(
                              padding: EdgeInsets.all(4),
                              child: Icon(Icons.delete_outline_rounded,
                                  size: 20, color: AppColors.lostDark),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
        if (me == null)
          OutlinedButton(
            onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const LoginScreen())),
            child: const Text('Connectez-vous pour commenter'),
          )
        else
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _comment,
                  minLines: 1,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    hintText: 'Écrire un commentaire…',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.skyDeep,
                  minimumSize: const Size(52, 52),
                ),
                onPressed: _sending ? null : _send,
                icon: const Icon(Icons.send_rounded),
              ),
            ],
          ),
      ],
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile(this.icon, this.label, this.value);

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: AppColors.softShadow,
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: const BoxDecoration(
              color: AppColors.skyPale,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppColors.skyDeep),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        color: Color(0xFF51708A), fontSize: 12)),
                Text(value,
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 16)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Petite carte OpenStreetMap non interactive avec le repère de l'objet.
class _MapCard extends StatelessWidget {
  const _MapCard(this.position);

  final LatLng position;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 200,
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        boxShadow: AppColors.softShadow,
      ),
      child: FlutterMap(
        options: MapOptions(
          initialCenter: position,
          initialZoom: 15,
          interactionOptions:
              const InteractionOptions(flags: InteractiveFlag.none),
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.example.lost_found',
          ),
          MarkerLayer(markers: [
            Marker(
              point: position,
              width: 44,
              height: 44,
              alignment: Alignment.topCenter,
              child: const Icon(Icons.location_on_rounded,
                  size: 44, color: AppColors.lost),
            ),
          ]),
          const RichAttributionWidget(
            attributions: [TextSourceAttribution('© OpenStreetMap')],
          ),
        ],
      ),
    );
  }
}
