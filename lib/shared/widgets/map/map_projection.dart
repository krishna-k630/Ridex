import 'dart:ui';

import '../../models/lat_lng.dart';
import '../../models/map_camera.dart';

/// Converts lat/lng ↔ screen for the simulated map.
/// Swap this for Google Maps projection when credentials are available.
class MapProjection {
  const MapProjection({
    required this.size,
    required this.camera,
  });

  final Size size;
  final MapCamera camera;

  /// Degrees visible at zoom 14 baseline.
  double get _span {
    final double base = 0.045;
    return base / (camera.zoom / 14);
  }

  Offset toOffset(LatLng point) {
    final double x =
        ((point.longitude - camera.center.longitude) / _span + 0.5) * size.width;
    final double y =
        ((camera.center.latitude - point.latitude) / _span + 0.5) * size.height;
    return Offset(x, y);
  }

  LatLng toLatLng(Offset offset) {
    final double lng =
        camera.center.longitude + ((offset.dx / size.width) - 0.5) * _span;
    final double lat =
        camera.center.latitude - ((offset.dy / size.height) - 0.5) * _span;
    return LatLng(lat, lng);
  }
}
