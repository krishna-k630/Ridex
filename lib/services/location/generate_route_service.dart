import 'package:dio/dio.dart';

import '../../core/errors/exceptions.dart';
import '../../core/network/api_client.dart';
import '../../core/utils/app_logger.dart';
import '../../core/utils/polyline_decoder.dart';
import '../../features/ride_booking/domain/entities/route_info.dart';
import '../../shared/models/lat_lng.dart';

/// Fetches a road route polyline from the RideX backend `/generate-route`.
///
/// Call once per orderId — never on GPS ticks.
class GenerateRouteService {
  GenerateRouteService(this._apiClient);

  final ApiClient _apiClient;

  final Set<String> _fetchedOrderIds = {};

  /// Returns whether [orderId] already received a successful fetch this session.
  bool hasFetched(String orderId) => _fetchedOrderIds.contains(orderId);

  void clearCache([String? orderId]) {
    if (orderId == null) {
      _fetchedOrderIds.clear();
    } else {
      _fetchedOrderIds.remove(orderId);
    }
  }

  Future<RouteInfo> fetchRouteOnce({required String orderId}) =>
      _fetch(orderId: orderId);

  /// Reroute from the captain's current position after a real deviation.
  /// Rate-limited by the caller; never called per GPS fix.
  Future<RouteInfo> fetchRouteFrom({
    required String orderId,
    required LatLng origin,
  }) => _fetch(orderId: orderId, origin: origin);

  Future<RouteInfo> _fetch({required String orderId, LatLng? origin}) async {
    final String id = orderId.trim();
    if (id.isEmpty) {
      throw const ServerException('orderId is required for /generate-route');
    }

    try {
      AppLogger.i('Route', 'POST /generate-route orderId=$id');
      final Response<dynamic> response = await _apiClient.dio.post<dynamic>(
        '/generate-route',
        data: {
          'orderId': id,
          if (origin != null)
            'origin': {'lat': origin.latitude, 'lng': origin.longitude},
        },
      );

      final Map<String, dynamic> root =
          _asMap(response.data) ?? <String, dynamic>{};
      final Map<String, dynamic> payload = _asMap(root['route']) ?? root;

      final String encoded =
          (payload['encodedPolyline'] as String?)?.trim() ?? '';
      if (encoded.isEmpty) {
        throw const ServerException(
          'Backend returned an empty encodedPolyline.',
        );
      }

      final List<LatLng> points = PolylineDecoder.decode(encoded);
      if (points.length < 2) {
        throw const ServerException(
          'Backend polyline could not be decoded into a usable route.',
        );
      }

      final int distanceMeters = _readInt(payload['distanceMeters']) ?? 0;
      final int durationSeconds = _parseDurationSeconds(payload['duration']);

      _fetchedOrderIds.add(id);
      AppLogger.i(
        'Route',
        'OK points=${points.length} distance=${distanceMeters}m duration=${durationSeconds}s '
            'first=${points.first.latitude},${points.first.longitude}',
      );
      return RouteInfo(
        polylinePoints: points,
        distanceMeters: distanceMeters > 0
            ? distanceMeters
            : _estimateMeters(points),
        durationSeconds: durationSeconds > 0 ? durationSeconds : 60,
        summary: 'backend:$id',
      );
    } on DioException catch (error) {
      AppLogger.e('Route', 'POST /generate-route failed', error);
      throw ServerException(
        error.response?.data?.toString() ??
            error.message ??
            'Failed to call /generate-route',
      );
    }
  }

  Map<String, dynamic>? _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return value.map((key, val) => MapEntry(key.toString(), val));
    }
    return null;
  }

  int? _readInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.round();
    if (value is String) return int.tryParse(value);
    return null;
  }

  /// Accepts `900s`, `900`, or `PT900S`-like strings.
  int _parseDurationSeconds(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is num) return value.round();
    final String raw = value.toString().trim().toLowerCase();
    if (raw.isEmpty) return 0;
    final String digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    return int.tryParse(digits) ?? 0;
  }

  int _estimateMeters(List<LatLng> points) {
    // Rough fallback if backend omits distanceMeters.
    return (points.length * 25).clamp(50, 50000);
  }
}
