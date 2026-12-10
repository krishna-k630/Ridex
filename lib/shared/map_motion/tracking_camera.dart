import 'dart:math' as math;

import '../models/lat_lng.dart';
import 'geo_math.dart';
import 'map_animation_config.dart';

/// Axis-aligned frame for the remaining ride, in latitude/longitude.
class TrackingRouteBounds {
  const TrackingRouteBounds({
    required this.south,
    required this.north,
    required this.west,
    required this.east,
  });

  final double south;
  final double north;
  final double west;
  final double east;

  double get diagonalMeters =>
      GeoMath.meters(LatLng(south, west), LatLng(north, east));

  @override
  String toString() =>
      'S${south.toStringAsFixed(5)} W${west.toStringAsFixed(5)} '
      'N${north.toStringAsFixed(5)} E${east.toStringAsFixed(5)}';
}

/// Points and bounds for the live camera. Zoom is left to LatLngBounds.
abstract final class TrackingCamera {
  /// Small inner margin. Overlay insets already live on GoogleMap.padding,
  /// so this must stay small or the route is fitted into a box that is too tight
  /// and the map opens zoomed out.
  static const double boundsPaddingPx = 24;

  /// Captain, the remaining blue line, and the current stage endpoint.
  ///
  /// Pickup is included only before the ride starts. Destination is included
  /// only after the ride starts. Completed coordinates are not added here;
  /// [remaining] must already be the trimmed polyline.
  static List<LatLng> framePoints({
    required LatLng? captain,
    required List<LatLng> remaining,
    required bool rideStarted,
    LatLng? pickup,
    LatLng? destination,
  }) {
    final List<LatLng> points = <LatLng>[];
    if (captain != null) points.add(captain);
    points.addAll(remaining);
    if (!rideStarted && pickup != null) points.add(pickup);
    if (rideStarted && destination != null) points.add(destination);
    return points;
  }

  /// Bounds Google Maps can fit. A collapsed span is expanded just enough
  /// for `newLatLngBounds` to accept it. The zoom itself is not chosen here.
  static TrackingRouteBounds? boundsFor(List<LatLng> points) {
    if (points.isEmpty) return null;
    double south = points.first.latitude;
    double north = south;
    double west = points.first.longitude;
    double east = west;
    for (final LatLng point in points) {
      if (point.latitude < south) south = point.latitude;
      if (point.latitude > north) north = point.latitude;
      if (point.longitude < west) west = point.longitude;
      if (point.longitude > east) east = point.longitude;
    }
    const double minSpan = 0.0004;
    if (north - south < minSpan) {
      final double mid = (north + south) / 2;
      south = mid - minSpan / 2;
      north = mid + minSpan / 2;
    }
    if (east - west < minSpan) {
      final double mid = (east + west) / 2;
      west = mid - minSpan / 2;
      east = mid + minSpan / 2;
    }
    return TrackingRouteBounds(
      south: south,
      north: north,
      west: west,
      east: east,
    );
  }

  /// True when [next] is short enough that the framed route should zoom in.
  static bool shortened(TrackingRouteBounds previous, TrackingRouteBounds next) {
    final double before = previous.diagonalMeters;
    if (before < 80) return false;
    return next.diagonalMeters < before * 0.72;
  }

  /// Whether [point] sits in the map area that is not covered by overlays.
  /// [region] is the full camera region. Padding is removed using the view size.
  static bool inUnobstructedArea({
    required LatLng point,
    required TrackingRouteBounds region,
    required double paddingTop,
    required double paddingBottom,
    required double paddingLeft,
    required double paddingRight,
    required double viewWidth,
    required double viewHeight,
  }) {
    if (viewWidth <= 1 || viewHeight <= 1) return true;
    final double latSpan = region.north - region.south;
    final double lngSpan = region.east - region.west;
    if (latSpan <= 0 || lngSpan <= 0) return true;
    final double top = (paddingTop / viewHeight).clamp(0.0, 0.45);
    final double bottom = (paddingBottom / viewHeight).clamp(0.0, 0.7);
    final double left = (paddingLeft / viewWidth).clamp(0.0, 0.4);
    final double right = (paddingRight / viewWidth).clamp(0.0, 0.4);
    final double south = region.south + latSpan * bottom;
    final double north = region.north - latSpan * top;
    final double west = region.west + lngSpan * left;
    final double east = region.east - lngSpan * right;
    if (north <= south || east <= west) return true;
    return point.latitude >= south &&
        point.latitude <= north &&
        point.longitude >= west &&
        point.longitude <= east;
  }

  /// Meters ahead of the bike that put it [MapAnimationConfig.followBelowCenter]
  /// below the center of the padded map. Zoom is the overview zoom, so the
  /// offset tracks the road the user can actually see.
  static double lookAheadMeters({
    required double zoom,
    required double latitude,
    required double visibleHeightPx,
  }) {
    final double height = visibleHeightPx.isFinite && visibleHeightPx > 80
        ? visibleHeightPx
        : 480;
    final double safeZoom = zoom.isFinite ? zoom.clamp(3, 21).toDouble() : 15;
    final double metersPerPixel = 156543.03392 *
        math.cos(latitude * math.pi / 180).abs().clamp(0.2, 1) /
        math.pow(2, safeZoom);
    final double pixels = height * MapAnimationConfig.followBelowCenter;
    return (pixels * metersPerPixel).clamp(48, 1600).toDouble();
  }

  /// Camera target in front of [bike], along [bearingDegrees].
  static LatLng followTarget({
    required LatLng bike,
    required double bearingDegrees,
    required double zoom,
    required double visibleHeightPx,
  }) {
    return GeoMath.offset(
      bike,
      bearingDegrees,
      lookAheadMeters(
        zoom: zoom,
        latitude: bike.latitude,
        visibleHeightPx: visibleHeightPx,
      ),
    );
  }
}
