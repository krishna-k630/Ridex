import 'package:flutter/services.dart';
import 'package:geocoding/geocoding.dart';

import '../../core/config/env_config.dart';
import '../../core/errors/exceptions.dart';
import '../../core/errors/failures.dart';
import '../../shared/models/lat_lng.dart';
import '../../shared/models/place_location.dart';
import 'google_geocoding_service.dart';

class ReverseGeocodingService {
  ReverseGeocodingService({
    Geocoding? geocoding,
    GoogleGeocodingService? googleGeocoding,
  })  : _geocoding = geocoding ?? Geocoding(),
        _google = googleGeocoding ?? GoogleGeocodingService();

  final Geocoding _geocoding;
  final GoogleGeocodingService _google;

  static final RegExp _plusCode = RegExp(
    r'^[23456789CFGHJMPQRVWX]{4,8}\+[23456789CFGHJMPQRVWX]{2,7}',
    caseSensitive: false,
  );

  Future<PlaceLocation> fromCoordinates(LatLng point) async {
    // Prefer Google Geocoding API for readable street addresses.
    if (EnvConfig.hasMapsWebKey) {
      try {
        final PlaceLocation? google = await _google.reverseGeocode(point);
        if (google != null && !_isPlusCodeLabel(google.name)) {
          return google;
        }
      } on AuthException {
        // Fall through to device geocoder.
      } on NetworkException {
        // Fall through.
      } on ServerException {
        // Fall through.
      } catch (_) {
        // Fall through.
      }
    }

    try {
      final List<Placemark> marks = await _geocoding.placemarkFromCoordinates(
        point.latitude,
        point.longitude,
      );
      if (marks.isEmpty) {
        throw const ServerFailure(
          'Unable to resolve address. Try again or pick pickup manually.',
        );
      }

      final Placemark mark = marks.first;
      final String? street = _join([mark.subThoroughfare, mark.thoroughfare]);
      final String? area = _firstNonEmpty([
        mark.subLocality,
        mark.locality,
      ]);
      final String name = _firstReadable([
            street,
            mark.street,
            mark.subLocality,
            mark.locality,
            mark.name,
          ]) ??
          'Current location';

      final String address = [
        street ?? mark.street,
        mark.subLocality,
        mark.locality,
        mark.administrativeArea,
        mark.postalCode,
        mark.country,
      ].whereType<String>().where((e) => e.trim().isNotEmpty).join(', ');

      return PlaceLocation(
        id:
            'gps_${point.latitude.toStringAsFixed(5)}_${point.longitude.toStringAsFixed(5)}',
        name: name,
        address: address.isEmpty ? name : address,
        coordinates: point,
        subtitle: area,
      );
    } on MissingPluginException {
      throw const ServerFailure(
        'Address lookup unavailable. Fully restart the app, then retry.',
      );
    } on PlatformException {
      throw const ServerFailure(
        'Address lookup failed. Try again or select pickup on the map.',
      );
    } on Failure {
      rethrow;
    } catch (_) {
      throw const ServerFailure(
        'Unable to resolve address. Try again or pick pickup manually.',
      );
    }
  }

  String? _join(List<String?> parts) {
    final String value =
        parts.whereType<String>().where((e) => e.trim().isNotEmpty).join(' ');
    return value.isEmpty ? null : value;
  }

  String? _firstNonEmpty(List<String?> values) {
    for (final String? value in values) {
      if (value != null && value.trim().isNotEmpty) return value.trim();
    }
    return null;
  }

  String? _firstReadable(List<String?> values) {
    for (final String? value in values) {
      if (value == null || value.trim().isEmpty) continue;
      if (_isPlusCodeLabel(value)) continue;
      return value.trim();
    }
    return null;
  }

  bool _isPlusCodeLabel(String value) {
    final String trimmed = value.trim();
    return _plusCode.hasMatch(trimmed) &&
        !trimmed.contains(',') &&
        trimmed.length < 24;
  }
}
