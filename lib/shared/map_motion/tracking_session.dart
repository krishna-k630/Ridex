import '../models/lat_lng.dart';
import 'geo_math.dart';
import 'heading_interpolator.dart';
import 'route_progress_tracker.dart';
import 'vehicle_marker_animator.dart';

/// Presentation-only motion. Socket samples stay in the BLoC; this glides the
/// marker, heading, and remaining polyline between them.
class TrackingSession {
  final VehicleMarkerAnimator animator = VehicleMarkerAnimator();
  final RouteProgressTracker progress = RouteProgressTracker();

  List<LatLng> route = const [];
  List<LatLng> remaining = const [];
  double remainingMeters = 0;
  double speedMps = 0;
  double _shownConsumed = 0;
  double _consumedFrom = 0;
  double _consumedTo = 0;

  LatLng? get position => animator.position;
  double get heading => animator.heading;
  bool get closeFollow => animator.hasTraveled;
  bool get animating => animator.isMoving;

  bool setRoute(List<LatLng> next) {
    if (_same(route, next)) return false;
    route = List<LatLng>.from(next);
    progress.reset();
    _shownConsumed = 0;
    _consumedFrom = 0;
    _consumedTo = 0;
    remaining = List<LatLng>.from(next);
    final LatLng? point = animator.position;
    if (point != null && next.length >= 2) {
      final RouteSlice slice = progress.project(point, next);
      _shownConsumed = progress.consumedMeters;
      _consumedFrom = _shownConsumed;
      _consumedTo = _shownConsumed;
      remaining = slice.remaining;
      remainingMeters = slice.remainingMeters;
    }
    return true;
  }

  void ingest({
    required LatLng next,
    required double headingDegrees,
    required double speedMps,
    required double accuracyMeters,
    required DateTime now,
  }) {
    this.speedMps = speedMps;
    animator.ingest(
      next: next,
      headingDegrees: headingDegrees,
      speedMps: speedMps,
      accuracyMeters: accuracyMeters,
      now: now,
    );
    if (route.length < 2) {
      remaining = route;
      return;
    }
    final RouteHit hit = progress.measure(next, route);
    _consumedFrom = _shownConsumed;
    _consumedTo = !hit.deviated && hit.alongMeters > _shownConsumed
        ? hit.alongMeters
        : _shownConsumed;
    if (!animator.isMoving) {
      _applyConsumed(_consumedTo);
      _pinToRoad();
    }
  }

  /// True when the rendered pose or the visible polyline changed.
  bool tick(DateTime now) {
    final bool moved = animator.tick(now);
    if (route.length < 2) return moved;
    final double t = animator.moveProgress(now);
    final double shown = _consumedFrom + (_consumedTo - _consumedFrom) * t;
    final bool trimChanged = (shown - _shownConsumed).abs() > 0.4;
    if (!moved && !trimChanged) return false;
    _applyConsumed(shown);
    _pinToRoad();
    return true;
  }

  void stop() => animator.stop();

  /// Keeps the marker on the decoded road while progress advances, so a
  /// corner is followed instead of cut by a straight GPS chord.
  void _pinToRoad() {
    if (_consumedTo <= _consumedFrom + 0.8 || remaining.isEmpty) return;
    animator.position = remaining.first;
    final RouteSlice ahead = progress.sliceAt(route, _shownConsumed + 18);
    if (ahead.remaining.length < 2) return;
    final double bearing = GeoMath.bearing(
      ahead.remaining.first,
      ahead.remaining[1],
    );
    animator.heading = HeadingInterpolator.lerp(animator.heading, bearing, 0.22);
  }

  void _applyConsumed(double shown) {
    _shownConsumed = shown;
    if (!animator.isMoving) progress.commit(_shownConsumed);
    final RouteSlice slice = progress.sliceAt(route, _shownConsumed);
    remaining = slice.remaining;
    remainingMeters = slice.remainingMeters;
  }

  bool _same(List<LatLng> a, List<LatLng> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
