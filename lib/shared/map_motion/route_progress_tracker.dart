import '../models/lat_lng.dart';
import 'geo_math.dart';
import 'map_animation_config.dart';

class RouteSlice {
  const RouteSlice({
    required this.remaining,
    required this.remainingMeters,
    required this.deviated,
  });

  final List<LatLng> remaining;
  final double remainingMeters;
  final bool deviated;
}

/// Keeps the original polyline and only advances a consumed distance.
/// GPS jitter behind the bike cannot restore a section that was already passed.
class RouteProgressTracker {
  double _consumed = 0;

  double get consumedMeters => _consumed;

  void reset() => _consumed = 0;

  void commit(double alongMeters) {
    if (alongMeters > _consumed) _consumed = alongMeters;
  }

  /// Advances progress to this GPS fix. Off-route fixes do not move it backward
  /// or forward.
  RouteSlice project(LatLng point, List<LatLng> route) {
    final RouteHit hit = measure(point, route);
    if (!hit.deviated && hit.alongMeters > _consumed) {
      _consumed = hit.alongMeters;
    }
    return sliceAt(route, _consumed, deviated: hit.deviated);
  }

  /// Where [point] sits on [route], without changing committed progress.
  RouteHit measure(LatLng point, List<LatLng> route) {
    if (route.length < 2) {
      return const RouteHit(alongMeters: 0, distanceMeters: 0);
    }
    final _Hit hit = _nearest(point, route);
    return RouteHit(
      alongMeters: hit.alongMeters,
      distanceMeters: hit.distanceMeters,
    );
  }

  RouteSlice sliceAt(List<LatLng> route, double consumed, {bool deviated = false}) {
    if (route.length < 2) {
      return RouteSlice(
        remaining: List<LatLng>.from(route),
        remainingMeters: 0,
        deviated: deviated,
      );
    }
    final List<LatLng> remaining = _slice(route, consumed);
    return RouteSlice(
      remaining: remaining,
      remainingMeters: _length(remaining),
      deviated: deviated,
    );
  }

  _Hit _nearest(LatLng point, List<LatLng> route) {
    double along = 0;
    double bestDistance = double.infinity;
    double bestAlong = _consumed;
    for (int i = 0; i < route.length - 1; i++) {
      final LatLng a = route[i];
      final LatLng b = route[i + 1];
      final double seg = GeoMath.meters(a, b);
      if (seg < 0.4) {
        along += seg;
        continue;
      }
      final double segEnd = along + seg;
      if (segEnd < _consumed - 1) {
        along = segEnd;
        continue;
      }
      final _Proj proj = _project(point, a, b);
      final double candidateAlong =
          (along + proj.t * seg).clamp(_consumed, segEnd);
      final LatLng onLine = a.lerp(b, ((candidateAlong - along) / seg).clamp(0, 1));
      final double distance = GeoMath.meters(point, onLine);
      if (distance < bestDistance) {
        bestDistance = distance;
        bestAlong = candidateAlong;
      }
      along = segEnd;
    }
    if (bestDistance == double.infinity) {
      return _Hit(_consumed, MapAnimationConfig.deviationMeters + 1);
    }
    return _Hit(bestAlong, bestDistance);
  }

  _Proj _project(LatLng point, LatLng a, LatLng b) {
    final double ax = a.longitude;
    final double ay = a.latitude;
    final double bx = b.longitude;
    final double by = b.latitude;
    final double px = point.longitude;
    final double py = point.latitude;
    final double dx = bx - ax;
    final double dy = by - ay;
    final double len2 = dx * dx + dy * dy;
    if (len2 == 0) return const _Proj(0);
    final double t = (((px - ax) * dx) + ((py - ay) * dy)) / len2;
    return _Proj(t.clamp(0, 1));
  }

  List<LatLng> _slice(List<LatLng> route, double consumed) {
    double along = 0;
    for (int i = 0; i < route.length - 1; i++) {
      final LatLng a = route[i];
      final LatLng b = route[i + 1];
      final double seg = GeoMath.meters(a, b);
      if (along + seg >= consumed || i == route.length - 2) {
        final double t = seg < 0.4 ? 0 : ((consumed - along) / seg).clamp(0, 1);
        final LatLng start = a.lerp(b, t);
        return <LatLng>[start, ...route.sublist(i + 1)];
      }
      along += seg;
    }
    return <LatLng>[route.last];
  }

  double _length(List<LatLng> points) {
    double total = 0;
    for (int i = 0; i < points.length - 1; i++) {
      total += GeoMath.meters(points[i], points[i + 1]);
    }
    return total;
  }
}

class RouteHit {
  const RouteHit({required this.alongMeters, required this.distanceMeters});

  final double alongMeters;
  final double distanceMeters;

  bool get deviated => distanceMeters > MapAnimationConfig.deviationMeters;
}

class _Hit {
  const _Hit(this.alongMeters, this.distanceMeters);
  final double alongMeters;
  final double distanceMeters;
}

class _Proj {
  const _Proj(this.t);
  final double t;
}
