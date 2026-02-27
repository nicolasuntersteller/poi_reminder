// lib/core/utils/logger.dart — Simple logging utility.

/// Lightweight logger that wraps `print` for now.
/// Swap with a real logging package later if needed.
class AppLogger {
  static void info(String message) {
    // ignore: avoid_print
    print('[INFO]  $message');
  }

  static void warning(String message) {
    // ignore: avoid_print
    print('[WARN]  $message');
  }

  static void error(String message, [Object? error, StackTrace? stack]) {
    // ignore: avoid_print
    print('[ERROR] $message');
    if (error != null) {
      // ignore: avoid_print
      print('        $error');
    }
  }
}
