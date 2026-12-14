import 'package:flutter/material.dart';

import '../models/annonce.dart';
import '../models/categorie.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';
import '../widgets/annonce_card.dart';
import '../widgets/sky_decor.dart';

/// Liste complète des annonces avec recherche et filtres.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _db = FirestoreService();
  late final Stream<List<Annonce>> _annonces = _db.allAnnonces();
  late final Stream<List<Categorie>> _categories = _db.categories();
  final _query = TextEditingController();
  final _lieu = TextEditingController();
  String? _type;
  String? _categorie;
  DateTime? _from;

  @override
  void dispose() {
    _query.dispose();
    _lieu.dispose();
    super.dispose();
  }

  bool _matches(Annonce a) {
    final q = _query.text.trim().toLowerCase();
    if (q.isNotEmpty &&
        !'${a.titre} ${a.description}'.toLowerCase().contains(q)) {
      return false;
    }
    final lieu = _lieu.text.trim().toLowerCase();
    if (lieu.isNotEmpty && !a.lieu.toLowerCase().contains(lieu)) return false;
    if (_type != null && a.type != _type) return false;
    if (_categorie != null && a.categorie != _categorie) return false;
    if (_from != null && a.date.isBefore(_from!)) return false;
    return true;
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _from ?? DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 730)),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _from = picked);
  }

  void _reset() => setState(() {
        _query.clear();
        _lieu.clear();
        _type = null;
        _categorie = null;
        _from = null;
      });

  Widget _pill(String label, bool selected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.skyDeep : Colors.white,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: selected ? AppColors.skyDeep : AppColors.skyLight,
            width: 1.5,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: selected ? Colors.white : AppColors.skyDeep,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          SkyHeader(
            title: 'Rechercher',
            subtitle: 'Par nom, catégorie, date ou lieu',
            child: TextField(
              controller: _query,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                hintText: 'Clés, téléphone, sac…',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _pill('Tout', _type == null,
                        () => setState(() => _type = null)),
                    _pill('Perdus', _type == 'perdu',
                        () => setState(() => _type = 'perdu')),
                    _pill('Trouvés', _type == 'trouve',
                        () => setState(() => _type = 'trouve')),
                  ],
                ),
                const SizedBox(height: 14),
                StreamBuilder<List<Categorie>>(
                  stream: _categories,
                  builder: (context, snap) {
                    final names = (snap.data?.isNotEmpty ?? false)
                        ? snap.data!.map((c) => c.nom).toList()
                        : defaultCategories.keys.toList();
                    return Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _pill('Toutes catégories', _categorie == null,
                            () => setState(() => _categorie = null)),
                        for (final n in names)
                          _pill(n, _categorie == n,
                              () => setState(() => _categorie = n)),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _lieu,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          labelText: 'Lieu',
                          prefixIcon: Icon(Icons.place_rounded),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(22),
                        onTap: _pickDate,
                        child: InputDecorator(
                          decoration: InputDecoration(
                            labelText: 'Depuis le',
                            prefixIcon: const Icon(Icons.event_rounded),
                            suffixIcon: _from == null
                                ? null
                                : IconButton(
                                    icon: const Icon(Icons.close_rounded),
                                    onPressed: () =>
                                        setState(() => _from = null),
                                  ),
                          ),
                          child: Text(
                              _from == null ? 'Toutes' : formatDate(_from!)),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                StreamBuilder<List<Annonce>>(
                  stream: _annonces,
                  builder: (context, snap) {
                    if (snap.hasError) {
                      return const InfoBox('Impossible de charger les annonces.');
                    }
                    if (!snap.hasData) {
                      return const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    final items = snap.data!.where(_matches).toList();
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${items.length} résultat${items.length > 1 ? 's' : ''}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w900, fontSize: 18),
                              ),
                            ),
                            TextButton(
                              onPressed: _reset,
                              child: const Text('Réinitialiser'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        if (items.isEmpty)
                          const InfoBox('Aucun objet ne correspond.',
                              icon: Icons.search_off_rounded)
                        else
                          for (final a in items) AnnonceCard(a),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
