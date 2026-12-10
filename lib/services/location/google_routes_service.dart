import 'package:dio/dio.dart';

import '../../core/config/env_config.dart';
import '../../core/errors/exceptions.dart';
import '../../core/utils/polyline_decoder.dart';
import '../../features/ride_booking/domain/entities/route_info.dart';
import '../../shared/models/lat_lng.dart';

/// Fetches road routes via Google Directions API (encoded polyline).
///
/// Architecture is ready to swap the base URL to a backend Maps proxy
/// (`MAPS_PROXY_BASE_URL`) or Google Routes API v2 without UI changes.
class GoogleRoutesService {
  GoogleRoutesService({Dio? dio}) : _dio = dio ?? Dio();

  final Dio _dio;

  String get _key {
    final String key = EnvConfig.mapsApiKey.trim();
    if (key.isEmpty) {
      throw const AuthException(
        'MAPS_API_KEY missing. Run with --dart-define-from-file=keys/maps_api.json',
      );
    }
    return key;
  }

  String get _directionsUrl {
    if (EnvConfig.useMapsProxy) {
      return '${EnvConfig.mapsProxyBaseUrl}/directions';
    }
    return 'https://maps.googleapis.com/maps/api/directions/json';
  }

  Future<RouteInfo> fetchDrivingRoute({
    required LatLng origin,
    required LatLng destination,
    List<LatLng> waypoints = const [],
  }) async {
    try {
      final Response<dynamic> response = await _dio.get<dynamic>(
        _directionsUrl,
        queryParameters: {
          'origin': '${origin.latitude},${origin.longitude}',
          'destination': '${destination.latitude},${destination.longitude}',
          'mode': 'driving',
          'alternatives': false,
          'key': _key,
          if (waypoints.isNotEmpty)
            'waypoints': waypoints
                .map((w) => '${w.latitude},${w.longitude}')
                .join('|'),
        },
      );

      final Map<String, dynamic> data = response.data as Map<String, dynamic>;
      final String status = data['status'] as String? ?? 'UNKNOWN';
      if (status == 'ZERO_RESULTS') {
        throw const ServerException(
          'No driving route found between these locations.',
        );
      }
      if (status != 'OK') {
        throw ServerException(
          data['error_message'] as String? ??
              'Directions request failed ($status)',
        );
      }

      final List<dynamic> routes = data['routes'] as List<dynamic>? ?? const [];
      if (routes.isEmpty) {
        throw const ServerException('No route returned by Directions API.');
      }

      final Map<String, dynamic> route =
          routes.first as Map<String, dynamic>;
      final Map<String, dynamic> overview =
          route['overview_polyline'] as Map<String, dynamic>;
      final String encoded = overview['points'] as String? ?? '';
      final List<LatLng> points = PolylineDecoder.decode(encoded);

      int distanceMeters = 0;
      int durationSeconds = 0;
      final List<dynamic> legs = route['legs'] as List<dynamic>? ?? const [];
      for (final dynamic legRaw in legs) {
        final Map<String, dynamic> leg = legRaw as Map<String, dynamic>;
        distanceMeters +=
            (leg['distance'] as Map<String, dynamic>?)?['value'] as int? ?? 0;
        durationSeconds +=
            (leg['duration'] as Map<String, dynamic>?)?['value'] as int? ?? 0;
      }

      if (points.length < 2) {
        throw const ServerException('Route polyline could not be decoded.');
      }

      return RouteInfo(
        polylinePoints: points,
        distanceMeters: distanceMeters,
        durationSeconds: durationSeconds,
        summary: route['summary'] as String?,
      );
    } on DioException catch (e) {
      throw NetworkException(e.message ?? 'Network error while fetching route');
    }
  }
}
