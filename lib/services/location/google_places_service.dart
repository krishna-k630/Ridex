import 'package:dio/dio.dart';
import 'package:uuid/uuid.dart';

import '../../core/config/env_config.dart';
import '../../core/errors/exceptions.dart';
import '../../shared/models/lat_lng.dart';
import '../../shared/models/place_location.dart';

class PlaceSuggestion {
  const PlaceSuggestion({
    required this.placeId,
    required this.primaryText,
    required this.secondaryText,
  });

  final String placeId;
  final String primaryText;
  final String secondaryText;
}

/// Google Places Autocomplete + Details.
///
/// Uses [EnvConfig.mapsApiKey] from `--dart-define-from-file`.
/// Production apps should call these endpoints through [EnvConfig.mapsProxyBaseUrl].
class GooglePlacesService {
  GooglePlacesService({Dio? dio, Uuid? uuid})
      : _dio = dio ?? Dio(),
        _uuid = uuid ?? const Uuid();

  final Dio _dio;
  final Uuid _uuid;
  String? _sessionToken;

  String startSession() {
    _sessionToken = _uuid.v4();
    return _sessionToken!;
  }

  void endSession() => _sessionToken = null;

  String get _key {
    final String key = EnvConfig.mapsApiKey.trim();
    if (key.isEmpty) {
      throw const AuthException(
        'MAPS_API_KEY missing. Run with --dart-define-from-file=keys/maps_api.json',
      );
    }
    return key;
  }

  String get _autocompleteUrl {
    if (EnvConfig.useMapsProxy) {
      return '${EnvConfig.mapsProxyBaseUrl}/places/autocomplete';
    }
    return 'https://maps.googleapis.com/maps/api/place/autocomplete/json';
  }

  String get _detailsUrl {
    if (EnvConfig.useMapsProxy) {
      return '${EnvConfig.mapsProxyBaseUrl}/places/details';
    }
    return 'https://maps.googleapis.com/maps/api/place/details/json';
  }

  Future<List<PlaceSuggestion>> autocomplete({
    required String query,
    LatLng? bias,
  }) async {
    final String input = query.trim();
    if (input.isEmpty) {
      return const [];
    }

    _sessionToken ??= _uuid.v4();

    try {
      final Response<dynamic> response = await _dio.get<dynamic>(
        _autocompleteUrl,
        queryParameters: {
          'input': input,
          'key': _key,
          'components': 'country:in',
          'language': 'en',
          'sessiontoken': _sessionToken,
          if (bias != null) ...{
            'location': '${bias.latitude},${bias.longitude}',
            'radius': 50000,
          },
        },
      );

      final Map<String, dynamic> data = response.data as Map<String, dynamic>;
      final String status = data['status'] as String? ?? 'UNKNOWN';
      if (status == 'ZERO_RESULTS') {
        return const [];
      }
      if (status != 'OK') {
        throw ServerException(
          data['error_message'] as String? ??
              'Places autocomplete failed ($status)',
        );
      }

      final List<dynamic> predictions =
          data['predictions'] as List<dynamic>? ?? const [];
      return predictions.map((raw) {
        final Map<String, dynamic> item = raw as Map<String, dynamic>;
        final Map<String, dynamic>? structured =
            item['structured_formatting'] as Map<String, dynamic>?;
        return PlaceSuggestion(
          placeId: item['place_id'] as String,
          primaryText: structured?['main_text'] as String? ??
              item['description'] as String? ??
              'Place',
          secondaryText: structured?['secondary_text'] as String? ??
              item['description'] as String? ??
              '',
        );
      }).toList();
    } on DioException catch (e) {
      throw NetworkException(e.message ?? 'Network error during Places search');
    }
  }

  Future<PlaceLocation> fetchPlaceDetails(String placeId) async {
    try {
      final Response<dynamic> response = await _dio.get<dynamic>(
        _detailsUrl,
        queryParameters: {
          'place_id': placeId,
          'fields': 'place_id,name,formatted_address,geometry',
          'key': _key,
          'sessiontoken': _sessionToken,
          'language': 'en',
        },
      );

      endSession();

      final Map<String, dynamic> data = response.data as Map<String, dynamic>;
      final String status = data['status'] as String? ?? 'UNKNOWN';
      if (status != 'OK') {
        throw ServerException(
          data['error_message'] as String? ??
              'Place details failed ($status)',
        );
      }

      final Map<String, dynamic> result =
          data['result'] as Map<String, dynamic>;
      final Map<String, dynamic> geometry =
          result['geometry'] as Map<String, dynamic>;
      final Map<String, dynamic> location =
          geometry['location'] as Map<String, dynamic>;

      final String name = result['name'] as String? ?? 'Selected place';
      final String address =
          result['formatted_address'] as String? ?? name;
      final String id = result['place_id'] as String? ?? placeId;

      return PlaceLocation(
        id: id,
        placeId: id,
        name: name,
        address: address,
        coordinates: LatLng(
          (location['lat'] as num).toDouble(),
          (location['lng'] as num).toDouble(),
        ),
      );
    } on DioException catch (e) {
      throw NetworkException(
        e.message ?? 'Network error while fetching place details',
      );
    }
  }
}
