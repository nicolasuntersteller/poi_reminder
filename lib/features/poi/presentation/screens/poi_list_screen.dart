// lib/features/poi/presentation/screens/poi_list_screen.dart — POI list view.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/poi_providers.dart';
import '../widgets/app_drawer.dart';

/// Displays all saved POIs as a scrollable list.
class PoiListScreen extends ConsumerWidget {
  const PoiListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final poisAsync = ref.watch(poiListProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Mes POI')),
      drawer: const AppDrawer(),
      body: poisAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Erreur : $err')),
        data: (pois) {
          if (pois.isEmpty) {
            return const Center(child: Text('Aucun POI enregistré.'));
          }

          return ListView.builder(
            itemCount: pois.length,
            itemBuilder: (context, index) {
              final poi = pois[index];
              return ListTile(
                leading: Icon(
                  Icons.location_on,
                  color: poi.active ? Colors.green : Colors.grey,
                ),
                title: Text(poi.name),
                subtitle: Text(
                  '${poi.latitude.toStringAsFixed(5)}, '
                  '${poi.longitude.toStringAsFixed(5)}',
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('${poi.radiusMeters.round()} m'),
                    const SizedBox(width: 4),
                    IconButton(
                      icon: const Icon(Icons.map_outlined),
                      tooltip: 'Voir sur la carte',
                      onPressed: () {
                        final lat = poi.latitude.toStringAsFixed(6);
                        final lon = poi.longitude.toStringAsFixed(6);
                        final r = poi.radiusMeters.toStringAsFixed(1);
                        context.go('/?lat=$lat&lon=$lon&radius=$r');
                      },
                    ),
                  ],
                ),
                onTap: () => context.push('/detail/${poi.id}'),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/create'),
        child: const Icon(Icons.add),
      ),
    );
  }
}
