import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/annonce.dart';
import '../models/app_user.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';
import '../widgets/annonce_card.dart';
import '../widgets/app_fields.dart';
import '../widgets/sky_decor.dart';
import 'admin_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nom = TextEditingController();
  final _prenom = TextEditingController();
  final _db = FirestoreService();
  final User? _user = FirebaseAuth.instance.currentUser;
  AppUser? _profile;
  Stream<List<Annonce>>? _mine;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final user = _user;
    if (user == null) return;
    _mine = _db.annoncesOf(user.uid);
    _db.getUser(user.uid).then((p) {
      if (!mounted) return;
      setState(() {
        _profile = p;
        _nom.text = p?.nom ?? '';
        _prenom.text = p?.prenom ?? '';
      });
    }).catchError((_) {});
  }

  @override
  void dispose() {
    _nom.dispose();
    _prenom.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await _db.updateUserNames(_user!.uid, _nom.text.trim(), _prenom.text.trim());
      await _user.updateDisplayName(_prenom.text.trim());
      if (mounted) showMessage(context, 'Profil mis à jour ✨');
    } catch (_) {
      if (mounted) showMessage(context, 'Mise à jour impossible.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _user;
    if (user == null) {
      return Scaffold(
        appBar: AppBar(backgroundColor: Colors.transparent),
        body: const Padding(
          padding: EdgeInsets.all(24),
          child: InfoBox('Connectez-vous pour voir votre profil.'),
        ),
      );
    }
    final initial = (_prenom.text.isNotEmpty ? _prenom.text : user.email ?? '?')
        .characters
        .first
        .toUpperCase();
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          SkyHeader(
            title: 'Mon profil',
            subtitle: user.email,
            trailing: CircleAvatar(
              radius: 24,
              backgroundColor: Colors.white,
              foregroundColor: AppColors.skyDeep,
              child: Text(initial,
                  style: const TextStyle(
                      fontWeight: FontWeight.w900, fontSize: 20)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Form(
                  key: _formKey,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(18, 20, 18, 6),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: AppColors.softShadow,
                    ),
                    child: Column(
                      children: [
                        AppField(
                          controller: _prenom,
                          label: 'Prénom',
                          icon: Icons.person_outline_rounded,
                        ),
                        AppField(
                          controller: _nom,
                          label: 'Nom',
                          icon: Icons.badge_outlined,
                        ),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: InputDecorator(
                            decoration: const InputDecoration(
                              labelText: 'E-mail (non modifiable)',
                              prefixIcon: Icon(Icons.mail_outline_rounded),
                            ),
                            child: Text(user.email ?? ''),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: LoadingButton(
                            label: 'Enregistrer',
                            loading: _saving,
                            onPressed: _save,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_profile?.isAdmin ?? false) ...[
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.sun,
                      foregroundColor: AppColors.ink,
                    ),
                    onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const AdminScreen())),
                    icon: const Icon(Icons.admin_panel_settings_rounded),
                    label: const Text('Administration'),
                  ),
                ],
                const SizedBox(height: 28),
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
                    const Text('Mes annonces',
                        style: TextStyle(
                            fontSize: 22, fontWeight: FontWeight.w900)),
                  ],
                ),
                const SizedBox(height: 14),
                StreamBuilder<List<Annonce>>(
                  stream: _mine,
                  builder: (context, snap) {
                    if (snap.hasError) {
                      return const InfoBox('Impossible de charger vos annonces.');
                    }
                    if (!snap.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snap.data!.isEmpty) {
                      return const InfoBox(
                          'Vous n\'avez pas encore publié d\'annonce.');
                    }
                    return Column(
                        children: [for (final a in snap.data!) AnnonceCard(a)]);
                  },
                ),
                const SizedBox(height: 18),
                OutlinedButton.icon(
                  onPressed: () async {
                    final nav = Navigator.of(context);
                    await AuthService().signOut();
                    nav.popUntil((r) => r.isFirst);
                  },
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text('Se déconnecter'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
