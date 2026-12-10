import '../models/lat_lng.dart';
import 'geo_math.dart';
import 'heading_interpolator.dart';
import 'map_animation_config.dart';

/// Linear glide between GPS samples. Does not invent motion after the last fix.
class VehicleMarkerAnimator {
  LatLng? position;
  double heading = 0;
  bool hasTraveled = false;

  LatLng? _from;
  LatLng? _to;
  DateTime? _moveStart;
  DateTime? _previousSampleAt;

  /// How long the current glide lasts. Matches the measured GPS gap.
  int moveDurationMs = MapAnimationConfig.bikeMoveMs;

  double _rotFrom = 0;
  double _rotTo = 0;
  DateTime? _rotStart;

  bool get isMoving => _moveStart != null;

  double moveProgress(DateTime now) {
    final DateTime? start = _moveStart;
    if (start == null) return 1;
    return (now.difference(start).inMilliseconds / moveDurationMs).clamp(0.0, 1.0);
  }

  void ingest({
    required LatLng next,
    required double headingDegrees,
    required double speedMps,
    required double accuracyMeters,
    required DateTime now,
  }) {
    if (position == null) {
      position = next;
      heading = HeadingInterpolator.normalize(headingDegrees);
      hasTraveled = speedMps >= MapAnimationConfig.stationarySpeedMps;
      _previousSampleAt = now;
      moveDurationMs = MapAnimationConfig.bikeMoveMs;
      return;
    }

    final double distance = GeoMath.meters(position!, next);
    final double jitter = mathMax(
      MapAnimationConfig.stationaryMeters,
      accuracyMeters * 0.5,
    );
    final bool parked = distance <= jitter &&
        speedMps < MapAnimationConfig.stationarySpeedMps;
    if (parked) return;

    final int gap = _previousSampleAt == null
        ? 0
        : now.difference(_previousSampleAt!).inMilliseconds;
    _previousSampleAt = now;
    moveDurationMs = gap >= 800 && gap <= 12000
        ? (gap * 0.92).round().clamp(700, 5000).toInt()
        : MapAnimationConfig.bikeMoveMs;

    hasTraveled = true;
    if (distance >= MapAnimationConfig.snapJumpMeters) {
      position = next;
      _from = null;
      _to = null;
      _moveStart = null;
      _snapHeading(next, headingDegrees, speedMps, distance);
      return;
    }

    _from = position;
    _to = next;
    _moveStart = now;
    _beginRotation(
      toward: _resolveHeading(
        from: position!,
        to: next,
        reported: headingDegrees,
        speedMps: speedMps,
        distance: distance,
      ),
      now: now,
      moving: true,
    );
  }

  /// Returns true when the rendered pose changed.
  bool tick(DateTime now) {
    bool changed = false;
    if (_moveStart != null && _from != null && _to != null) {
      final double t = (now.difference(_moveStart!).inMilliseconds /
              moveDurationMs)
          .clamp(0.0, 1.0);
      final LatLng next = _from!.lerp(_to!, t);
      if (next != position) {
        position = next;
        changed = true;
      }
      if (t >= 1) {
        position = _to;
        _moveStart = null;
        _from = null;
        _to = null;
      }
    }
    if (_rotStart != null) {
      final double raw = (now.difference(_rotStart!).inMilliseconds /
              MapAnimationConfig.rotationMs)
          .clamp(0, 1);
      final double nextHeading =
          HeadingInterpolator.lerp(_rotFrom, _rotTo, HeadingInterpolator.ease(raw));
      if ((nextHeading - heading).abs() > 0.05) {
        heading = nextHeading;
        changed = true;
      }
      if (raw >= 1) {
        heading = HeadingInterpolator.normalize(_rotTo);
        _rotStart = null;
      }
    }
    return changed;
  }

  void stop() {
    _moveStart = null;
    _rotStart = null;
    _from = null;
    _to = null;
  }

  void _snapHeading(
    LatLng next,
    double reported,
    double speedMps,
    double distance,
  ) {
    heading = _resolveHeading(
      from: position!,
      to: next,
      reported: reported,
      speedMps: speedMps,
      distance: distance,
    );
    _rotStart = null;
  }

  void _beginRotation({
    required double toward,
    required DateTime now,
    required bool moving,
  }) {
    if (!moving) return;
    final double delta = HeadingInterpolator.shortestDelta(heading, toward).abs();
    if (delta < MapAnimationConfig.minRotationDegrees) return;
    _rotFrom = heading;
    _rotTo = HeadingInterpolator.normalize(toward);
    _rotStart = now;
  }

  double _resolveHeading({
    required LatLng from,
    required LatLng to,
    required double reported,
    required double speedMps,
    required double distance,
  }) {
    final bool missing = reported.isNaN || reported < 0;
    final double travel = GeoMath.bearing(from, to);
    if (missing || (reported == 0 && speedMps < 0.3 && distance > 8)) {
      return travel;
    }
    return reported;
  }
}

double mathMax(double a, double b) => a > b ? a : b;
