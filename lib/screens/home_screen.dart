import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/annonce.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';
import '../widgets/annonce_card.dart';
import '../widgets/radar_hero.dart';
import '../widgets/sky_decor.dart';
import 'add_annonce_screen.dart';
import 'login_screen.dart';
import 'profile_screen.dart';
import 'register_screen.dart';
import 'search_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _auth = AuthService();
  late final Stream<List<Annonce>> _annonces =
      FirestoreService().latestAnnonces();
  String? _filter; // null = tout, 'perdu' ou 'trouve'

  void _open(Widget screen) => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _auth.userChanges,
      builder: (context, snapshot) {
        final user = snapshot.data;
        return Scaffold(
          floatingActionButton: user == null
              ? null
              : FloatingActionButton.extended(
                  onPressed: () => _open(const AddAnnonceScreen()),
                  backgroundColor: AppColors.sun,
                  foregroundColor: AppColors.ink,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text(
                    'Publier',
                    style: TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
          body: ListView(
            padding: EdgeInsets.zero,
            children: [
              _header(user),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 96),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (user == null) ..._guestActions(),
                    _quickActions(user),
                    const SizedBox(height: 26),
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
                        const Expanded(
                          child: Text(
                            'Dernières annonces',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.3,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => _open(const SearchScreen()),
                          child: const Text('Voir tout'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _filters(),
                    const SizedBox(height: 16),
                    _latest(),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _headerButton(IconData icon, String tooltip, VoidCallback onPressed) =>
      IconButton(
        tooltip: tooltip,
        style: IconButton.styleFrom(
          backgroundColor: Colors.white.withAlpha(190),
          foregroundColor: AppColors.ink,
        ),
        icon: Icon(icon),
        onPressed: onPressed,
      );

  Widget _header(User? user) {
    final name = user?.displayName;
    return ClipPath(
      clipper: const WaveClipper(),
      child: Container(
        decoration: const BoxDecoration(gradient: AppColors.gradient),
        child: Stack(
          children: [
            const Positioned.fill(child: DriftingClouds()),
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 12, 64),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
                          decoration: BoxDecoration(
                            color: Colors.white.withAlpha(190),
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SunDot(size: 12),
                              SizedBox(width: 8),
                              Text(
                                'Lost & Found',
                                style: TextStyle(
                                  color: AppColors.ink,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        if (user != null) ...[
                          _headerButton(Icons.person_rounded, 'Mon profil',
                              () => _open(const ProfileScreen())),
                          const SizedBox(width: 6),
                          _headerButton(Icons.logout_rounded, 'Se déconnecter',
                              _auth.signOut),
                        ] else
                          const SizedBox(height: 48),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const RadarHero(),
                    const SizedBox(height: 16),
                    Text(
                      user == null
                          ? 'Perdu ? Trouvé ?\nOn vous reconnecte.'
                          : 'Bonjour ${name ?? ''} 👋',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 28,
                        height: 1.2,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _guestActions() => [
        FilledButton(
          onPressed: () => _open(const LoginScreen()),
          child: const Text('Se connecter'),
        ),
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed: () => _open(const RegisterScreen()),
          child: const Text('Créer un compte'),
        ),
        const SizedBox(height: 22),
      ];

  /// Accès rapides du tableau de bord.
  Widget _quickActions(User? user) {
    return Row(
      children: [
        Expanded(
          child: _QuickTile(
            icon: Icons.search_rounded,
            label: 'Rechercher',
            onTap: () => _open(const SearchScreen()),
          ),
        ),
        if (user != null) ...[
          const SizedBox(width: 12),
          Expanded(
            child: _QuickTile(
              icon: Icons.inventory_2_rounded,
              label: 'Mes annonces',
              onTap: () => _open(const ProfileScreen()),
            ),
          ),
        ],
      ],
    );
  }

  Widget _filters() {
    const options = <String?, String>{
      null: 'Tout',
      'perdu': 'Perdus',
      'trouve': 'Trouvés',
    };
    return Row(
      children: [
        for (final option in options.entries) ...[
          GestureDetector(
            onTap: () => setState(() => _filter = option.key),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
              decoration: BoxDecoration(
                color: _filter == option.key ? AppColors.skyDeep : Colors.white,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                  color: _filter == option.key
                      ? AppColors.skyDeep
                      : AppColors.skyLight,
                  width: 1.5,
                ),
              ),
              child: Text(
                option.value,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color:
                      _filter == option.key ? Colors.white : AppColors.skyDeep,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ],
    );
  }

  Widget _latest() {
    return StreamBuilder<List<Annonce>>(
      stream: _annonces,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const InfoBox('Impossible de charger les annonces.');
        }
        if (!snapshot.hasData) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        // Filtre appliqué aux 5 dernières annonces affichées ici.
        final items = snapshot.data!
            .where((a) => _filter == null || a.type == _filter)
            .toList();
        if (items.isEmpty) {
          return const InfoBox('Aucune annonce pour le moment.');
        }
        return Column(children: [for (final a in items) AnnonceCard(a)]);
      },
    );
  }
}

class _QuickTile extends StatelessWidget {
  const _QuickTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: AppColors.softShadow,
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: const BoxDecoration(
                color: AppColors.skyPale,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: AppColors.skyDeep),
            ),
            const SizedBox(height: 8),
            Text(label,
                style: const TextStyle(
                    fontWeight: FontWeight.w800, color: AppColors.ink)),
          ],
        ),
      ),
    );
  }
}
