// lib/app/router.dart — GoRouter configuration.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/poi/presentation/screens/poi_list_screen.dart';
import '../features/poi/presentation/screens/poi_detail_screen.dart';
import '../features/poi/presentation/screens/poi_create_screen.dart';
import '../features/poi/presentation/screens/poi_edit_screen.dart';
import '../features/poi/presentation/screens/poi_map_screen.dart';

/// Named route paths.
abstract class AppRoutes {
  static const map = '/';
  static const list = '/list';
  static const create = '/create';
  static const detail = '/detail/:id';
  static const edit = '/edit/:id';
}

/// Provides the application router.
final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.map,
    routes: [
      GoRoute(
        path: AppRoutes.map,
        name: 'map',
        builder: (context, state) {
          final lat = double.tryParse(state.uri.queryParameters['lat'] ?? '');
          final lon = double.tryParse(state.uri.queryParameters['lon'] ?? '');
          final radius = double.tryParse(state.uri.queryParameters['radius'] ?? '');
          return PoiMapScreen(
            focusLatitude: lat,
            focusLongitude: lon,
            focusRadiusMeters: radius,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.list,
        name: 'list',
        builder: (context, state) => const PoiListScreen(),
      ),
      GoRoute(
        path: AppRoutes.create,
        name: 'create',
        builder: (context, state) {
          // Accept optional ?lat=...&lon=... query parameters.
          final lat = double.tryParse(state.uri.queryParameters['lat'] ?? '');
          final lon = double.tryParse(state.uri.queryParameters['lon'] ?? '');
          return PoiCreateScreen(initialLatitude: lat, initialLongitude: lon);
        },
      ),
      GoRoute(
        path: AppRoutes.detail,
        name: 'detail',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return PoiDetailScreen(poiId: id);
        },
      ),
      GoRoute(
        path: AppRoutes.edit,
        name: 'edit',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return PoiEditScreen(poiId: id);
        },
      ),
    ],
  );
});
