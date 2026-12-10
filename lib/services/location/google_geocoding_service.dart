import 'package:dio/dio.dart';

import '../../core/config/env_config.dart';
import '../../core/errors/exceptions.dart';
import '../../shared/models/lat_lng.dart';
import '../../shared/models/place_location.dart';

/// Reverse geocoding via Google Geocoding API (readable addresses, not Plus Codes).
class GoogleGeocodingService {
  GoogleGeocodingService({Dio? dio}) : _dio = dio ?? Dio();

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

  String get _url {
    if (EnvConfig.useMapsProxy) {
      return '${EnvConfig.mapsProxyBaseUrl}/geocode';
    }
    return 'https://maps.googleapis.com/maps/api/geocode/json';
  }

  Future<PlaceLocation?> reverseGeocode(LatLng point) async {
    try {
      final Response<dynamic> response = await _dio.get<dynamic>(
        _url,
        queryParameters: {
          'latlng': '${point.latitude},${point.longitude}',
          'key': _key,
          'language': 'en',
          'result_type':
              'street_address|premise|subpremise|route|neighborhood|sublocality|locality',
        },
      );

      final Map<String, dynamic> data = response.data as Map<String, dynamic>;
      final String status = data['status'] as String? ?? 'UNKNOWN';
      if (status == 'ZERO_RESULTS') {
        // Retry without result_type filter for broader matches.
        return await _reverseUnfiltered(point);
      }
      if (status != 'OK') {
        throw ServerException(
          data['error_message'] as String? ??
              'Geocoding failed ($status)',
        );
      }

      return _parseFirstResult(data, point) ?? await _reverseUnfiltered(point);
    } on DioException catch (e) {
      throw NetworkException(e.message ?? 'Network error during geocoding');
    }
  }

  Future<PlaceLocation?> _reverseUnfiltered(LatLng point) async {
    final Response<dynamic> response = await _dio.get<dynamic>(
      _url,
      queryParameters: {
        'latlng': '${point.latitude},${point.longitude}',
        'key': _key,
        'language': 'en',
      },
    );
    final Map<String, dynamic> data = response.data as Map<String, dynamic>;
    if ((data['status'] as String?) != 'OK') return null;
    return _parseFirstResult(data, point);
  }

  PlaceLocation? _parseFirstResult(Map<String, dynamic> data, LatLng point) {
    final List<dynamic> results = data['results'] as List<dynamic>? ?? const [];
    for (final dynamic raw in results) {
      final Map<String, dynamic> result = raw as Map<String, dynamic>;
      final String formatted =
          (result['formatted_address'] as String?)?.trim() ?? '';
      if (formatted.isEmpty || _isPlusCodeOnly(formatted)) continue;

      final List<dynamic> components =
          result['address_components'] as List<dynamic>? ?? const [];
      final String? premise = _component(components, 'premise');
      final String? streetNumber = _component(components, 'street_number');
      final String? route = _component(components, 'route');
      final String? subLocality = _component(components, 'sublocality') ??
          _component(components, 'sublocality_level_1') ??
          _component(components, 'neighborhood');
      final String? locality = _component(components, 'locality');
      final String? state =
          _component(components, 'administrative_area_level_1');
      final String? pincode = _component(components, 'postal_code');

      final String name = _firstNonEmpty([
            premise,
            [
              if (streetNumber != null) streetNumber,
              if (route != null) route,
            ].join(' ').trim(),
            subLocality,
            locality,
          ]) ??
          formatted.split(',').first.trim();

      final String address = [
        if (streetNumber != null || route != null)
          [streetNumber, route].whereType<String>().join(' ').trim(),
        subLocality,
        locality,
        state,
        pincode,
      ].whereType<String>().where((e) => e.trim().isNotEmpty).join(', ');

      return PlaceLocation(
        id:
            'gps_${point.latitude.toStringAsFixed(5)}_${point.longitude.toStringAsFixed(5)}',
        name: _isPlusCodeOnly(name) ? (locality ?? 'Current location') : name,
        address: address.isNotEmpty ? address : formatted,
        coordinates: point,
        subtitle: locality,
      );
    }
    return null;
  }

  String? _component(List<dynamic> components, String type) {
    for (final dynamic raw in components) {
      final Map<String, dynamic> item = raw as Map<String, dynamic>;
      final List<dynamic> types = item['types'] as List<dynamic>? ?? const [];
      if (types.contains(type)) {
        return item['long_name'] as String?;
      }
    }
    return null;
  }

  String? _firstNonEmpty(List<String?> values) {
    for (final String? value in values) {
      if (value != null && value.trim().isNotEmpty) return value.trim();
    }
    return null;
  }

  bool _isPlusCodeOnly(String value) {
    final String trimmed = value.trim();
    if (RegExp(r'^[23456789CFGHJMPQRVWX]{4,8}\+[23456789CFGHJMPQRVWX]{2,7}$',
            caseSensitive: false)
        .hasMatch(trimmed)) {
      return true;
    }
    // "XXXX+XX Locality" — strip leading plus code when alone as name.
    return RegExp(r'^[23456789CFGHJMPQRVWX]{4,8}\+[23456789CFGHJMPQRVWX]{2,7}\b',
            caseSensitive: false)
        .hasMatch(trimmed) &&
        trimmed.split(',').length <= 2 &&
        !trimmed.contains('Road') &&
        !trimmed.contains('Street');
  }
}
