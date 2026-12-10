import 'package:flutter/foundation.dart';

/// Console logger for `flutter run` debugging.
abstract final class AppLogger {
  /// Info logs are development-only: socket payloads contain precise
  /// locations and must not reach release logs.
  static void i(String tag, String message) {
    if (kReleaseMode) return;
    debugPrint('[RideX][$tag] $message');
  }

  static void e(String tag, String message, [Object? error]) {
    debugPrint(
      '[RideX][$tag] ERROR $message${error == null ? '' : ' → $error'}',
    );
  }
}
