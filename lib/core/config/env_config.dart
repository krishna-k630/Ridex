/// Environment configuration for RideX.
///
/// Google Maps SDK keys (Android/iOS) live in gitignored native config:
/// - `android/local.properties` → MAPS_API_KEY
/// - `ios/Flutter/Secrets.xcconfig` → MAPS_API_KEY
///
/// Places / Directions web-service calls use the same logical key via:
/// `flutter run --dart-define-from-file=keys/maps_api.json`
///
/// Backend integration (generate-route + socket):
/// `flutter run --dart-define=API_BASE_URL=https://gps-tracking-9edc.onrender.com --dart-define=SOCKET_URL=https://gps-tracking-9edc.onrender.com --dart-define-from-file=keys/maps_api.json`
abstract final class EnvConfig {
  static const String appEnv = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'mock',
  );

  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://gps-tracking-9edc.onrender.com',
  );

  static const String socketUrl = String.fromEnvironment(
    'SOCKET_URL',
    defaultValue: 'https://gps-tracking-9edc.onrender.com',
  );

  /// Integration test order id for the shared ngrok backend.
  static const String backendOrderId = String.fromEnvironment(
    'BACKEND_ORDER_ID',
    defaultValue: '846287r2tugjw32u4527425462424',
  );

  static const String backendCustomerId = String.fromEnvironment(
    'BACKEND_CUSTOMER_ID',
    defaultValue: 'CUST_1',
  );

  /// Web-service key for Places Autocomplete / Details / Directions.
  /// Prefer a backend proxy in production.
  static const String mapsApiKey = String.fromEnvironment('MAPS_API_KEY');

  /// Optional secure proxy base, e.g. https://api.ridex.app/maps
  static const String mapsProxyBaseUrl = String.fromEnvironment(
    'MAPS_PROXY_BASE_URL',
  );

  static const bool isMockMode = appEnv == 'mock';

  static bool get hasMapsWebKey => mapsApiKey.trim().isNotEmpty;

  static bool get useMapsProxy => mapsProxyBaseUrl.trim().isNotEmpty;

  /// True when API/socket point at a non-local backend (ngrok or production).
  static bool get hasLiveBackend {
    final String url = apiBaseUrl.trim().toLowerCase();
    return url.isNotEmpty &&
        !url.contains('ridex.local') &&
        !url.contains('localhost') &&
        !url.contains('127.0.0.1');
  }

  static bool get hasLiveSocket {
    final String url = socketUrl.trim().toLowerCase();
    return url.isNotEmpty &&
        !url.contains('ridex.local') &&
        !url.contains('localhost') &&
        !url.contains('127.0.0.1');
  }

  static bool get isNgrokHost =>
      apiBaseUrl.contains('ngrok') || socketUrl.contains('ngrok');

  static const String ngrokSkipBrowserWarningHeader =
      'ngrok-skip-browser-warning';
}
