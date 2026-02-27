// lib/features/poi/presentation/screens/poi_edit_screen.dart — Edit an existing POI.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/poi.dart';
import '../providers/poi_providers.dart';

/// Form screen for editing an existing POI.
class PoiEditScreen extends ConsumerStatefulWidget {
  final String poiId;

  const PoiEditScreen({super.key, required this.poiId});

  @override
  ConsumerState<PoiEditScreen> createState() => _PoiEditScreenState();
}

class _PoiEditScreenState extends ConsumerState<PoiEditScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _latCtrl = TextEditingController();
  final _lonCtrl = TextEditingController();
  final _radiusCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  bool _active = true;
  bool _initialized = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _latCtrl.dispose();
    _lonCtrl.dispose();
    _radiusCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  /// Pre-fill the form with the existing POI data (once).
  void _initFromPoi(Poi poi) {
    if (_initialized) return;
    _initialized = true;
    _nameCtrl.text = poi.name;
    _latCtrl.text = poi.latitude.toString();
    _lonCtrl.text = poi.longitude.toString();
    _radiusCtrl.text = poi.radiusMeters.toString();
    _noteCtrl.text = poi.note ?? '';
    _active = poi.active;
  }

  Future<void> _submit(Poi original) async {
    if (!_formKey.currentState!.validate()) return;

    final updated = original.copyWith(
      name: _nameCtrl.text.trim(),
      latitude: double.parse(_latCtrl.text.trim()),
      longitude: double.parse(_lonCtrl.text.trim()),
      radiusMeters: double.parse(_radiusCtrl.text.trim()),
      note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
      active: _active,
    );

    final repo = ref.read(poiRepositoryProvider);
    await repo.save(updated);
    ref.invalidate(poiListProvider);

    if (mounted) context.pop();
  }

  Future<void> _delete(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer ce POI ?'),
        content: const Text('Cette action est irréversible.'),
        actions: [
          TextButton(onPressed: () => ctx.pop(false), child: const Text('Annuler')),
          FilledButton(onPressed: () => ctx.pop(true), child: const Text('Supprimer')),
        ],
      ),
    );

    if (confirmed != true) return;

    final repo = ref.read(poiRepositoryProvider);
    await repo.delete(id);
    ref.invalidate(poiListProvider);

    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final poiAsync = ref.watch(poiProvider(widget.poiId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Modifier le POI'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Supprimer',
            onPressed: () => _delete(widget.poiId),
          ),
        ],
      ),
      body: poiAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Erreur : $err')),
        data: (poi) {
          if (poi == null) {
            return const Center(child: Text('POI introuvable.'));
          }

          _initFromPoi(poi);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  TextFormField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(labelText: 'Nom'),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Requis' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _latCtrl,
                    decoration: const InputDecoration(labelText: 'Latitude'),
                    keyboardType: TextInputType.number,
                    validator: (v) =>
                        double.tryParse(v ?? '') == null ? 'Nombre invalide' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _lonCtrl,
                    decoration: const InputDecoration(labelText: 'Longitude'),
                    keyboardType: TextInputType.number,
                    validator: (v) =>
                        double.tryParse(v ?? '') == null ? 'Nombre invalide' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _radiusCtrl,
                    decoration: const InputDecoration(labelText: 'Rayon (mètres)'),
                    keyboardType: TextInputType.number,
                    validator: (v) =>
                        double.tryParse(v ?? '') == null ? 'Nombre invalide' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _noteCtrl,
                    decoration: const InputDecoration(labelText: 'Note (optionnel)'),
                    maxLines: 3,
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    title: const Text('Actif'),
                    subtitle: const Text('Déclenche des rappels à proximité'),
                    value: _active,
                    onChanged: (v) => setState(() => _active = v),
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: () => _submit(poi),
                    icon: const Icon(Icons.save),
                    label: const Text('Enregistrer'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
