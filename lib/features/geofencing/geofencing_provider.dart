// lib/features/geofencing/geofencing_provider.dart — Geofencing Riverpod providers.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/geofencing_scheduler.dart';
import '../../core/services/location_service.dart';
import '../../core/services/notification_service.dart';
import '../../features/poi/presentation/providers/poi_providers.dart';

/// Provides the LocationService singleton.
final locationServiceProvider = Provider<LocationService>((ref) {
  return LocationService();
});

/// Provides the NotificationService singleton.
final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});

/// Provides the GeofencingScheduler.
final geofencingSchedulerProvider = Provider<GeofencingScheduler>((ref) {
  return GeofencingScheduler(
    location: ref.watch(locationServiceProvider),
    notification: ref.watch(notificationServiceProvider),
    rustBridge: ref.watch(rustBridgeProvider),
  );
});
