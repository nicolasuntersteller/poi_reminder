// lib/core/services/geofencing_scheduler.dart — Background geofence check.

import 'package:background_fetch/background_fetch.dart';

import '../../rust_bridge/rust_ffi.dart';
import 'location_service.dart';
import 'notification_service.dart';

/// Schedules periodic geofence evaluations in the background using
/// `background_fetch`. Each tick:
///   1. Gets the current GPS position.
///   2. Calls the Rust engine to check which POIs are within range.
///   3. Fires a local notification for every triggered POI.
class GeofencingScheduler {
  final LocationService _location;
  final NotificationService _notification;
  final RustBridge _rustBridge;

  GeofencingScheduler({
    required LocationService location,
    required NotificationService notification,
    required RustBridge rustBridge,
  })  : _location = location,
        _notification = notification,
        _rustBridge = rustBridge;

  /// Register the background fetch task. Call once at app startup.
  Future<void> register() async {
    await BackgroundFetch.configure(
      BackgroundFetchConfig(
        minimumFetchInterval: 15, // minutes
        stopOnTerminate: false,
        enableHeadless: true,
        startOnBoot: true,
      ),
      _onFetch,
      _onTimeout,
    );
  }

  /// Called by the OS when it's time to perform a background fetch.
  Future<void> _onFetch(String taskId) async {
    try {
      final position = await _location.getCurrentPosition();
      final triggered = await _rustBridge.geofenceTick(
        position.latitude,
        position.longitude,
      );

      for (final poi in triggered) {
        await _notification.show(
          id: poi.id.hashCode,
          title: 'Rappel POI',
          body: 'Vous êtes proche de : ${poi.name}',
        );
      }
    } catch (_) {
      // Silently ignore errors in background — don't crash the isolate.
    }

    BackgroundFetch.finish(taskId);
  }

  /// Called if the OS timed-out the background task.
  void _onTimeout(String taskId) {
    BackgroundFetch.finish(taskId);
  }
}
