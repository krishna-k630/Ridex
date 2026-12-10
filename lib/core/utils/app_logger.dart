import 'package:flutter/foundation.dart';

/// Console logger for `flutter run` debugging.
abstract final class AppLogger {
  static void i(String tag, String message) {
    debugPrint('[RideX][$tag] $message');
  }

  static void e(String tag, String message, [Object? error]) {
    debugPrint('[RideX][$tag] ERROR $message${error == null ? '' : ' → $error'}');
  }
}
