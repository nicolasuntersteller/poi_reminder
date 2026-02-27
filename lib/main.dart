// lib/main.dart — Application entry point.
//
// Initialises, in order:
//   1. Rust storage engine (SQLite via FFI)
//   2. Local notification channel
//   3. Background geofence scheduler
//   4. Flutter UI

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import 'app/app.dart';
import 'core/services/geofencing_scheduler.dart';
import 'core/services/location_service.dart';
import 'core/services/notification_service.dart';
import 'core/utils/logger.dart';
import 'rust_bridge/rust_ffi.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Initialise Rust storage.
  try {
    final bridge = RustBridge();
    final dir = await getApplicationDocumentsDirectory();
    final dbPath = '${dir.path}${Platform.pathSeparator}poi_reminder.db';
    final rc = bridge.initStorage(dbPath);
    if (rc != 0) {
      AppLogger.error('Failed to initialise Rust storage (code $rc)');
    } else {
      AppLogger.info('Rust storage initialised at $dbPath');
    }

    // 2. Initialise notifications.
    final notifications = NotificationService();
    await notifications.init();
    AppLogger.info('Notification service ready.');

    // 3. Register background geofencing.
    final scheduler = GeofencingScheduler(
      location: LocationService(),
      notification: notifications,
      rustBridge: bridge,
    );
    await scheduler.register();
    AppLogger.info('Geofencing scheduler registered.');
  } catch (e, st) {
    AppLogger.error('Startup initialisation failed', e, st);
  }

  // 4. Launch the UI.
  runApp(
    const ProviderScope(
      child: PoiReminderApp(),
    ),
  );
}
