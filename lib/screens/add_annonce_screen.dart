import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';

import '../models/annonce.dart';
import '../models/categorie.dart';
import '../services/firestore_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_fields.dart';
import '../widgets/auth_layout.dart';
import 'map_picker_screen.dart';

/// Création d'une annonce, ou modification si [annonce] est fourni.
class AddAnnonceScreen extends StatefulWidget {
  const AddAnnonceScreen({super.key, this.annonce});

  final Annonce? annonce;

  @override
  State<AddAnnonceScreen> createState() => _AddAnnonceScreenState();
}

class _AddAnnonceScreenState extends State<AddAnnonceScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _titre = TextEditingController(text: widget.annonce?.titre);
  late final _lieu = TextEditingController(text: widget.annonce?.lieu);
  late final _description =
      TextEditingController(text: widget.annonce?.description);
  final _db = FirestoreService();
  late final Stream<List<Categorie>> _categories = _db.categories();
  late String _type = widget.annonce?.type ?? 'perdu';
  late String _categorie = widget.annonce?.categorie ?? 'Clés';
  late DateTime _date = widget.annonce?.date ?? DateTime.now();
  late String _photoUrl = widget.annonce?.photoUrl ?? '';
  late double? _lat = widget.annonce?.latitude;
  late double? _lng = widget.annonce?.longitude;
  Uint8List? _photoBytes;
  bool _loading = false;

  bool get _editing => widget.annonce != null;

  @override
  void dispose() {
    _titre.dispose();
    _lieu.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickPhoto() async {
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1280,
        imageQuality: 80,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      setState(() => _photoBytes = bytes);
    } catch (_) {
      if (mounted) showMessage(context, 'Impossible de charger la photo.');
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      showMessage(context, 'Connectez-vous pour publier.');
      return;
    }
    setState(() => _loading = true);
    try {
      var photoUrl = _photoUrl;
      var photoFailed = false;
      if (_photoBytes != null) {
        try {
          photoUrl = await StorageService()
              .uploadPhoto(userId: user.uid, bytes: _photoBytes!);
        } catch (_) {
          photoFailed = true; // Storage non activé : on publie sans photo.
        }
      }
      final old = widget.annonce;
      final annonce = Annonce(
        id: old?.id ?? '',
        ownerId: user.uid,
        titre: _titre.text.trim(),
        description: _description.text.trim(),
        categorie: _categorie,
        type: _type,
        photoUrl: photoUrl,
        date: _date,
        lieu: _lieu.text.trim(),
        statut: old?.statut == 'recupere' ? 'recupere' : _type,
        latitude: _lat,
        longitude: _lng,
      );
      if (_editing) {
        await _db.updateAnnonce(annonce);
      } else {
        await _db.addAnnonce(annonce);
      }
      if (!mounted) return;
      showMessage(
        context,
        photoFailed
            ? 'Annonce enregistrée, mais la photo n\'a pas pu être envoyée (Firebase Storage activé ?).'
            : (_editing ? 'Annonce modifiée ✨' : 'Annonce publiée ✨'),
      );
      Navigator.of(context).pop();
    } catch (_) {
      if (mounted) showMessage(context, 'Enregistrement impossible. Réessayez.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _photoPicker() {
    final Widget content;
    if (_photoBytes != null) {
      content = Image.memory(_photoBytes!, fit: BoxFit.cover);
    } else if (_photoUrl.isNotEmpty) {
      content = Image.network(_photoUrl, fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => const SizedBox.shrink());
    } else {
      content = const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.add_a_photo_rounded, size: 34, color: AppColors.skyDeep),
          SizedBox(height: 6),
          Text('Ajouter une photo',
              style: TextStyle(
                  fontWeight: FontWeight.w800, color: AppColors.skyDeep)),
        ],
      );
    }
    return GestureDetector(
      onTap: _pickPhoto,
      child: Container(
        height: 150,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: AppColors.skyPale,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.skyLight, width: 2),
        ),
        child: SizedBox.expand(child: content),
      ),
    );
  }

  Widget _locationPicker() {
    final has = _lat != null && _lng != null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OutlinedButton.icon(
            onPressed: () async {
              final picked = await Navigator.of(context).push<LatLng>(
                MaterialPageRoute(
                  builder: (_) => MapPickerScreen(
                      initial: has ? LatLng(_lat!, _lng!) : null),
                ),
              );
              if (picked != null) {
                setState(() {
                  _lat = picked.latitude;
                  _lng = picked.longitude;
                });
              }
            },
            icon: Icon(has
                ? Icons.edit_location_alt_rounded
                : Icons.add_location_alt_rounded),
            label: Text(has ? 'Position choisie · modifier' : 'Placer sur la carte'),
          ),
          if (has)
            TextButton(
              onPressed: () => setState(() {
                _lat = null;
                _lng = null;
              }),
              child: const Text('Retirer la position'),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      title: _editing ? 'Modifier l\'annonce' : 'Nouvelle annonce',
      subtitle: 'Décrivez l\'objet, la communauté s\'occupe du reste.',
      icon: Icons.campaign_rounded,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: _TypeCard(
                    label: 'J\'ai perdu',
                    icon: Icons.help_outline_rounded,
                    color: AppColors.lost,
                    selected: _type == 'perdu',
                    onTap: () => setState(() => _type = 'perdu'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _TypeCard(
                    label: 'J\'ai trouvé',
                    icon: Icons.check_circle_outline_rounded,
                    color: AppColors.found,
                    selected: _type == 'trouve',
                    onTap: () => setState(() => _type = 'trouve'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            _photoPicker(),
            const SizedBox(height: 22),
            const Text('Catégorie',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 10),
            StreamBuilder<List<Categorie>>(
              stream: _categories,
              builder: (context, snap) {
                final names = (snap.data?.isNotEmpty ?? false)
                    ? snap.data!.map((c) => c.nom).toList()
                    : defaultCategories.keys.toList();
                if (!names.contains(_categorie)) {
                  if (_editing) {
                    names.add(_categorie);
                  } else {
                    _categorie = names.first;
                  }
                }
                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final n in names)
                      ChoiceChip(
                        avatar: Icon(
                          categoryIcon(n),
                          size: 18,
                          color: _categorie == n
                              ? Colors.white
                              : AppColors.skyDeep,
                        ),
                        label: Text(n),
                        selected: _categorie == n,
                        showCheckmark: false,
                        selectedColor: AppColors.skyDeep,
                        backgroundColor: Colors.white,
                        side: const BorderSide(color: AppColors.skyLight),
                        shape: const StadiumBorder(),
                        labelStyle: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: _categorie == n
                              ? Colors.white
                              : AppColors.skyDeep,
                        ),
                        onSelected: (_) => setState(() => _categorie = n),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: 22),
            AppField(
              controller: _titre,
              label: 'Titre (ex : Clés avec porte-clé bleu)',
              icon: Icons.title_rounded,
            ),
            AppField(
              controller: _lieu,
              label: 'Lieu',
              icon: Icons.place_rounded,
            ),
            _locationPicker(),
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: InkWell(
                borderRadius: BorderRadius.circular(22),
                onTap: _pickDate,
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Date',
                    prefixIcon: Icon(Icons.event_rounded),
                  ),
                  child: Text(formatDate(_date)),
                ),
              ),
            ),
            AppField(
              controller: _description,
              label: 'Description',
              icon: Icons.notes_rounded,
              maxLines: 4,
            ),
            const SizedBox(height: 6),
            LoadingButton(
              label: _editing ? 'Enregistrer' : 'Publier l\'annonce',
              loading: _loading,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}

class _TypeCard extends StatelessWidget {
  const _TypeCard({
    required this.label,
    required this.icon,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          color: selected ? color.withAlpha(36) : Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: selected ? color : AppColors.skyPale,
            width: 2,
          ),
        ),
        child: Column(
          children: [
            Icon(icon, size: 30, color: color),
            const SizedBox(height: 6),
            Text(
              label,
              style: const TextStyle(
                  fontWeight: FontWeight.w900, color: AppColors.ink),
            ),
          ],
        ),
      ),
    );
  }
}
