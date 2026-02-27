// lib/features/poi/presentation/screens/poi_detail_screen.dart — POI detail view.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/poi_providers.dart';

/// Shows the details of a single POI and allows deletion.
class PoiDetailScreen extends ConsumerWidget {
  final String poiId;

  const PoiDetailScreen({super.key, required this.poiId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final poiAsync = ref.watch(poiProvider(poiId));

    return Scaffold(
      appBar: AppBar(title: const Text('Détail POI')),
      body: poiAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Erreur : $err')),
        data: (poi) {
          if (poi == null) {
            return const Center(child: Text('POI introuvable.'));
          }

          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(poi.name,
                    style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 12),
                _info('Latitude', poi.latitude.toString()),
                _info('Longitude', poi.longitude.toString()),
                _info('Rayon', '${poi.radiusMeters.round()} m'),
                _info('Actif', poi.active ? 'Oui' : 'Non'),
                if (poi.note != null) ...[
                  const SizedBox(height: 12),
                  Text('Note :', style: Theme.of(context).textTheme.titleSmall),
                  Text(poi.note!),
                ],
                const Spacer(),
                Center(
                  child: FilledButton.tonalIcon(
                    onPressed: () async {
                      final confirmed = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Supprimer ce POI ?'),
                          content: const Text('Cette action est irréversible.'),
                          actions: [
                            TextButton(
                              onPressed: () => ctx.pop(false),
                              child: const Text('Annuler'),
                            ),
                            FilledButton(
                              onPressed: () => ctx.pop(true),
                              child: const Text('Supprimer'),
                            ),
                          ],
                        ),
                      );

                      if (confirmed != true) return;

                      final repo = ref.read(poiRepositoryProvider);
                      await repo.delete(poi.id);
                      ref.invalidate(poiListProvider);
                      if (context.mounted) context.pop();
                    },
                    icon: const Icon(Icons.delete),
                    label: const Text('Supprimer'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _info(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text('$label : ', style: const TextStyle(fontWeight: FontWeight.bold)),
          Text(value),
        ],
      ),
    );
  }
}
