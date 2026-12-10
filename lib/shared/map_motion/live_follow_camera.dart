import '../models/lat_lng.dart';
import 'heading_interpolator.dart';
import 'map_animation_config.dart';
import 'tracking_camera.dart';

enum RideCameraMode { overview, follow }

/// One camera command while the map is following the captain.
class FollowCameraFrame {
  const FollowCameraFrame({
    required this.target,
    required this.zoom,
    required this.bearing,
  });

  final LatLng target;
  final double zoom;
  final double bearing;
}

/// Overview first, then a heading-up follow that keeps the overview zoom.
///
/// Bounds fits stop once follow starts, so GPS ticks cannot zoom the map.
/// Bearing takes the short turn and is capped so the camera cannot spin 180°.
class LiveFollowCamera {
  RideCameraMode mode = RideCameraMode.overview;
  double? lockedZoom;
  double bearing = 0;

  bool _moved = false;
  bool _bearingSet = false;
  LatLng? _lastTarget;
  DateTime? _lastCommandAt;

  bool get movementStarted => _moved;

  void noteMovement(bool moving) {
    if (moving) _moved = true;
  }

  void lockZoom(double zoom) {
    if (mode == RideCameraMode.follow) return;
    if (!zoom.isFinite || zoom < 3 || zoom > 21) return;
    lockedZoom = zoom;
  }

  bool canBegin({required bool overviewFramed}) {
    return mode == RideCameraMode.overview &&
        overviewFramed &&
        _moved &&
        lockedZoom != null;
  }

  void begin() {
    mode = RideCameraMode.follow;
    _lastCommandAt = null;
  }

  /// Follow keeps the locked zoom. Overview still accepts bounds fits.
  bool acceptsBoundsFit() => mode == RideCameraMode.overview;

  /// Recenter after the captain has moved resumes follow instead of a new fit.
  bool recenterResumesFollow() {
    if (!_moved || lockedZoom == null) return false;
    mode = RideCameraMode.follow;
    _lastCommandAt = null;
    return true;
  }

  /// True while a moving captain's heading is still ahead of the camera.
  bool needsFrame({required double heading, required bool moving}) {
    if (mode != RideCameraMode.follow || !moving) return false;
    return HeadingInterpolator.shortestDelta(bearing, heading).abs() >=
        MapAnimationConfig.minRotationDegrees;
  }

  bool due(DateTime now, {bool force = false}) {
    if (force || _lastCommandAt == null) return true;
    return now.difference(_lastCommandAt!).inMilliseconds >=
        MapAnimationConfig.cameraTransitionMs;
  }

  FollowCameraFrame? frame({
    required LatLng bike,
    required double heading,
    required bool moving,
    required DateTime now,
    required double visibleHeightPx,
    bool force = false,
  }) {
    final double? zoom = lockedZoom;
    if (mode != RideCameraMode.follow || zoom == null) return null;
    if (!due(now, force: force)) return null;
    final double nextBearing = _proposeBearing(heading, moving: moving);
    final LatLng target = TrackingCamera.followTarget(
      bike: bike,
      bearingDegrees: nextBearing,
      zoom: zoom,
      visibleHeightPx: visibleHeightPx,
    );
    final bool shifted = _lastTarget == null ||
        _movedFar(_lastTarget!, target);
    final bool turned =
        HeadingInterpolator.shortestDelta(bearing, nextBearing).abs() >= 1;
    if (!force && !shifted && !turned) return null;
    bearing = nextBearing;
    _bearingSet = true;
    _lastTarget = target;
    _lastCommandAt = now;
    return FollowCameraFrame(target: target, zoom: zoom, bearing: bearing);
  }

  bool _movedFar(LatLng from, LatLng to) {
    final double lat = (from.latitude - to.latitude).abs();
    final double lng = (from.longitude - to.longitude).abs();
    return lat + lng > 0.00004;
  }

  double _proposeBearing(double desired, {required bool moving}) {
    final double from = _bearingSet ? bearing : 0;
    if (!moving) return from;
    final double want = HeadingInterpolator.normalize(desired);
    final double delta = HeadingInterpolator.shortestDelta(from, want);
    if (delta.abs() < MapAnimationConfig.minRotationDegrees) return from;
    final double step = delta
        .clamp(
          -MapAnimationConfig.maxCameraBearingStep,
          MapAnimationConfig.maxCameraBearingStep,
        )
        .toDouble();
    return HeadingInterpolator.normalize(from + step);
  }
}
