import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/annonce.dart';
import '../models/app_user.dart';
import '../models/categorie.dart';
import '../models/commentaire.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';
import '../widgets/annonce_card.dart';
import '../widgets/app_fields.dart';
import '../widgets/sky_decor.dart';

/// Page unique d'administration : utilisateurs, annonces, commentaires, catégories.
class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  final _db = FirestoreService();
  late final Future<AppUser?> _me = () {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    return uid == null ? Future<AppUser?>.value(null) : _db.getUser(uid);
  }();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AppUser?>(
      future: _me,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        if (!(snap.data?.isAdmin ?? false)) {
          return Scaffold(
            appBar: AppBar(backgroundColor: Colors.transparent),
            body: const Padding(
              padding: EdgeInsets.all(24),
              child: InfoBox('Accès réservé aux administrateurs.',
                  icon: Icons.lock_outline_rounded),
            ),
          );
        }
        return DefaultTabController(
          length: 4,
          child: Scaffold(
            body: Column(
              children: [
                const SkyHeader(
                  title: 'Administration',
                  subtitle: 'Utilisateurs, annonces, commentaires',
                ),
                const TabBar(
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  labelColor: AppColors.skyDeep,
                  unselectedLabelColor: Color(0xFF51708A),
                  indicatorColor: AppColors.sun,
                  indicatorWeight: 4,
                  labelStyle: TextStyle(fontWeight: FontWeight.w900),
                  tabs: [
                    Tab(text: 'Utilisateurs'),
                    Tab(text: 'Annonces'),
                    Tab(text: 'Commentaires'),
                    Tab(text: 'Catégories'),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      _UsersTab(_db, snap.data!.id),
                      _AnnoncesTab(_db),
                      _CommentsTab(_db),
                      _CategoriesTab(_db),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

Widget _list<T>(
  Stream<List<T>> stream,
  Widget Function(T) item, {
  String empty = 'Rien à afficher.',
}) {
  return StreamBuilder<List<T>>(
    stream: stream,
    builder: (context, snap) {
      if (snap.hasError) {
        return const Padding(
          padding: EdgeInsets.all(20),
          child: InfoBox('Chargement impossible (droits administrateur ?).'),
        );
      }
      if (!snap.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      if (snap.data!.isEmpty) {
        return Padding(padding: const EdgeInsets.all(20), child: InfoBox(empty));
      }
      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        children: [for (final x in snap.data!) item(x)],
      );
    },
  );
}

Future<void> _run(BuildContext context, Future<void> Function() action) async {
  try {
    await action();
  } catch (_) {
    if (context.mounted) showMessage(context, 'Action impossible.');
  }
}

BoxDecoration _cardDecoration() => BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      boxShadow: AppColors.softShadow,
    );

class _UsersTab extends StatelessWidget {
  const _UsersTab(this.db, this.myId);

  final FirestoreService db;
  final String myId;

  @override
  Widget build(BuildContext context) {
    return _list<AppUser>(db.allUsers(), (u) {
      final me = u.id == myId;
      return Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: _cardDecoration(),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: AppColors.skyPale,
              foregroundColor: AppColors.skyDeep,
              child: Text(u.prenom.isEmpty ? '?' : u.prenom[0].toUpperCase()),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${u.prenom} ${u.nom}${me ? ' (vous)' : ''}',
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                  Text(u.email,
                      style: const TextStyle(
                          color: Color(0xFF51708A), fontSize: 13)),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: u.isAdmin
                    ? AppColors.sun.withAlpha(90)
                    : AppColors.skyPale,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(u.isAdmin ? 'admin' : 'user',
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 12)),
            ),
            if (!me)
              PopupMenuButton<String>(
                onSelected: (v) async {
                  if (v == 'role') {
                    await _run(context,
                        () => db.setRole(u.id, u.isAdmin ? 'user' : 'admin'));
                  } else {
                    final ok = await confirmDialog(
                      context,
                      title: 'Supprimer ce profil ?',
                      message:
                          'Le profil de ${u.prenom} ${u.nom} sera supprimé de la base. '
                          'Son compte de connexion reste à retirer dans Firebase Authentication.',
                    );
                    if (ok && context.mounted) {
                      await _run(context, () => db.deleteUserProfile(u.id));
                    }
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                      value: 'role',
                      child: Text(u.isAdmin
                          ? 'Retirer le rôle admin'
                          : 'Passer admin')),
                  const PopupMenuItem(
                      value: 'delete', child: Text('Supprimer le profil')),
                ],
              ),
          ],
        ),
      );
    }, empty: 'Aucun utilisateur.');
  }
}

class _AnnoncesTab extends StatelessWidget {
  const _AnnoncesTab(this.db);

  final FirestoreService db;

  @override
  Widget build(BuildContext context) {
    return _list<Annonce>(
      db.allAnnonces(),
      (a) => Row(
        children: [
          Expanded(child: AnnonceCard(a)),
          IconButton(
            tooltip: 'Supprimer',
            icon: const Icon(Icons.delete_outline_rounded,
                color: AppColors.lostDark),
            onPressed: () async {
              final ok = await confirmDialog(
                context,
                title: 'Supprimer l\'annonce ?',
                message: '« ${a.titre} » sera supprimée définitivement.',
              );
              if (ok && context.mounted) {
                await _run(context, () => db.deleteAnnonce(a.id));
              }
            },
          ),
        ],
      ),
      empty: 'Aucune annonce.',
    );
  }
}

class _CommentsTab extends StatelessWidget {
  const _CommentsTab(this.db);

  final FirestoreService db;

  @override
  Widget build(BuildContext context) {
    return _list<Commentaire>(db.allCommentaires(), (c) {
      return Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.fromLTRB(16, 12, 6, 12),
        decoration: _cardDecoration(),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${c.auteur} · ${formatDate(c.date)}',
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 13)),
                  const SizedBox(height: 4),
                  Text(c.contenu),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Supprimer',
              icon: const Icon(Icons.delete_outline_rounded,
                  color: AppColors.lostDark),
              onPressed: () async {
                final ok = await confirmDialog(
                  context,
                  title: 'Supprimer le commentaire ?',
                  message: 'Cette action est définitive.',
                );
                if (ok && context.mounted) {
                  await _run(context, () => db.deleteCommentaire(c.id));
                }
              },
            ),
          ],
        ),
      );
    }, empty: 'Aucun commentaire.');
  }
}

class _CategoriesTab extends StatefulWidget {
  const _CategoriesTab(this.db);

  final FirestoreService db;

  @override
  State<_CategoriesTab> createState() => _CategoriesTabState();
}

class _CategoriesTabState extends State<_CategoriesTab> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final nom = _name.text.trim();
    if (nom.isEmpty) return;
    await _run(context, () => widget.db.addCategorie(nom));
    _name.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _name,
                  onSubmitted: (_) => _add(),
                  decoration: const InputDecoration(
                    hintText: 'Nouvelle catégorie',
                    prefixIcon: Icon(Icons.category_rounded),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.skyDeep,
                  minimumSize: const Size(52, 52),
                ),
                onPressed: _add,
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<List<Categorie>>(
            stream: widget.db.categories(),
            builder: (context, snap) {
              if (snap.hasError) {
                return const Padding(
                  padding: EdgeInsets.all(20),
                  child: InfoBox('Chargement impossible.'),
                );
              }
              if (!snap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final items = snap.data!;
              if (items.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      const InfoBox(
                          'Aucune catégorie en base : les catégories par défaut sont utilisées.'),
                      const SizedBox(height: 14),
                      OutlinedButton(
                        onPressed: () =>
                            _run(context, widget.db.seedCategories),
                        child: const Text('Créer les catégories par défaut'),
                      ),
                    ],
                  ),
                );
              }
              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                children: [
                  for (final c in items)
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.fromLTRB(16, 4, 6, 4),
                      decoration: _cardDecoration(),
                      child: Row(
                        children: [
                          Icon(categoryIcon(c.nom), color: AppColors.skyDeep),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(c.nom,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800)),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline_rounded,
                                color: AppColors.lostDark),
                            onPressed: () => _run(
                                context, () => widget.db.deleteCategorie(c.id)),
                          ),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
