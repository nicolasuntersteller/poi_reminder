// lib/features/poi/presentation/screens/poi_create_screen.dart — Create a new POI.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../domain/poi.dart';
import '../providers/poi_providers.dart';

/// Form screen for creating a new POI.
///
/// When [initialLatitude] and [initialLongitude] are provided (e.g. from a
/// long-press on the map), the coordinate fields are pre-filled.
class PoiCreateScreen extends ConsumerStatefulWidget {
  final double? initialLatitude;
  final double? initialLongitude;

  const PoiCreateScreen({
    super.key,
    this.initialLatitude,
    this.initialLongitude,
  });

  @override
  ConsumerState<PoiCreateScreen> createState() => _PoiCreateScreenState();
}

class _PoiCreateScreenState extends ConsumerState<PoiCreateScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  late final TextEditingController _latCtrl;
  late final TextEditingController _lonCtrl;
  final _radiusCtrl = TextEditingController(text: '200');
  final _noteCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _latCtrl = TextEditingController(
      text: widget.initialLatitude?.toStringAsFixed(6) ?? '',
    );
    _lonCtrl = TextEditingController(
      text: widget.initialLongitude?.toStringAsFixed(6) ?? '',
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _latCtrl.dispose();
    _lonCtrl.dispose();
    _radiusCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final poi = Poi(
      id: const Uuid().v4(),
      name: _nameCtrl.text.trim(),
      latitude: double.parse(_latCtrl.text.trim()),
      longitude: double.parse(_lonCtrl.text.trim()),
      radiusMeters: double.parse(_radiusCtrl.text.trim()),
      note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
    );

    final repo = ref.read(poiRepositoryProvider);
    await repo.save(poi);
    ref.invalidate(poiListProvider);

    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nouveau POI')),
      body: SingleChildScrollView(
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
                decoration:
                    const InputDecoration(labelText: 'Rayon (mètres)'),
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
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _submit,
                icon: const Icon(Icons.save),
                label: const Text('Enregistrer'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
