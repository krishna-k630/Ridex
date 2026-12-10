import 'dart:async';

import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';

import '../../core/errors/failures.dart';
import '../../shared/models/lat_lng.dart';

enum LocationPermissionResult {
  granted,
  denied,
  permanentlyDenied,
  serviceDisabled,
}

class GeolocationService {
  Future<bool> isLocationServiceEnabled() async {
    try {
      return await Geolocator.isLocationServiceEnabled();
    } on MissingPluginException {
      throw const PermissionFailure(
        'Location plugins are not ready. Fully restart the app (stop + flutter run).',
      );
    } on PlatformException catch (e) {
      throw PermissionFailure(
        e.message ?? 'Unable to check location services.',
      );
    }
  }

  Future<LocationPermissionResult> ensurePermission() async {
    try {
      final bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return LocationPermissionResult.serviceDisabled;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        return LocationPermissionResult.denied;
      }
      if (permission == LocationPermission.deniedForever) {
        return LocationPermissionResult.permanentlyDenied;
      }
      return LocationPermissionResult.granted;
    } on MissingPluginException {
      throw const PermissionFailure(
        'Location plugins are not ready. Fully restart the app (stop + flutter run).',
      );
    } on PlatformException catch (e) {
      throw PermissionFailure(
        e.message ?? 'Unable to request location permission.',
      );
    }
  }

  Future<LatLng> getCurrentCoordinates({
    LocationAccuracy accuracy = LocationAccuracy.high,
  }) async {
    final LocationPermissionResult permission = await ensurePermission();
    switch (permission) {
      case LocationPermissionResult.serviceDisabled:
        throw const PermissionFailure(
          'Location services are turned off. Enable GPS and try again.',
        );
      case LocationPermissionResult.denied:
        throw const PermissionFailure(
          'Location permission denied. Allow location access to continue.',
        );
      case LocationPermissionResult.permanentlyDenied:
        throw const PermissionFailure(
          'Location permission is permanently denied. Open settings to enable it.',
        );
      case LocationPermissionResult.granted:
        break;
    }

    try {
      final Position position = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: accuracy,
          timeLimit: const Duration(seconds: 20),
        ),
      );
      return LatLng(position.latitude, position.longitude);
    } on MissingPluginException {
      throw const PermissionFailure(
        'Location plugins are not ready. Fully restart the app (stop + flutter run).',
      );
    } on PlatformException catch (e) {
      throw PermissionFailure(e.message ?? 'Unable to read GPS coordinates.');
    } on TimeoutException {
      throw const PermissionFailure(
        'GPS timed out. Move outdoors or try again.',
      );
    }
  }

  Stream<LatLng> watchPosition({
    LocationAccuracy accuracy = LocationAccuracy.high,
    int distanceFilterMeters = 8,
  }) {
    return Geolocator.getPositionStream(
      locationSettings: LocationSettings(
        accuracy: accuracy,
        distanceFilter: distanceFilterMeters,
      ),
    ).map((p) => LatLng(p.latitude, p.longitude));
  }

  Future<bool> openAppSettings() async {
    try {
      return await Geolocator.openAppSettings();
    } catch (_) {
      return false;
    }
  }

  Future<bool> openLocationSettings() async {
    try {
      return await Geolocator.openLocationSettings();
    } catch (_) {
      return false;
    }
  }
}
