import 'package:flutter_test/flutter_test.dart';
import 'package:ridex_customer/shared/map_motion/heading_interpolator.dart';
import 'package:ridex_customer/shared/map_motion/live_follow_camera.dart';
import 'package:ridex_customer/shared/map_motion/map_animation_config.dart';
import 'package:ridex_customer/shared/map_motion/route_progress_tracker.dart';
import 'package:ridex_customer/shared/map_motion/tracking_camera.dart';
import 'package:ridex_customer/shared/map_motion/tracking_session.dart';
import 'package:ridex_customer/shared/map_motion/vehicle_marker_animator.dart';
import 'package:ridex_customer/shared/models/lat_lng.dart';

void main() {
  test('heading takes the short turn across north', () {
    expect(HeadingInterpolator.shortestDelta(359, 0), closeTo(1, 0.001));
    expect(HeadingInterpolator.shortestDelta(10, 350), closeTo(-20, 0.001));
    expect(HeadingInterpolator.lerp(350, 10, 0.5), closeTo(0, 0.001));
  });

  test('bike glides halfway between GPS fixes and does not run past the last fix', () {
    final VehicleMarkerAnimator animator = VehicleMarkerAnimator();
    final DateTime start = DateTime(2026, 12, 9, 8);
    const LatLng from = LatLng(17.4900, 78.3800);
    const LatLng to = LatLng(17.4910, 78.3800);
    animator.ingest(
      next: from,
      headingDegrees: 0,
      speedMps: 0,
      accuracyMeters: 5,
      now: start,
    );
    animator.ingest(
      next: to,
      headingDegrees: 0,
      speedMps: 4,
      accuracyMeters: 5,
      now: start,
    );
    animator.tick(start.add(const Duration(milliseconds: 1900)));
    expect(animator.position!.latitude, closeTo(17.4905, 0.00005));
    animator.tick(start.add(const Duration(milliseconds: 3800)));
    expect(animator.position!.latitude, closeTo(17.4910, 0.00001));
    animator.tick(start.add(const Duration(seconds: 20)));
    expect(animator.position!.latitude, closeTo(17.4910, 0.00001));
    expect(animator.isMoving, isFalse);
  });

  test('glide duration follows the measured GPS interval', () {
    final VehicleMarkerAnimator animator = VehicleMarkerAnimator();
    final DateTime start = DateTime(2026, 12, 9, 8);
    animator.ingest(
      next: const LatLng(17.4900, 78.3800),
      headingDegrees: 0,
      speedMps: 4,
      accuracyMeters: 5,
      now: start,
    );
    animator.ingest(
      next: const LatLng(17.4910, 78.3800),
      headingDegrees: 0,
      speedMps: 4,
      accuracyMeters: 5,
      now: start.add(const Duration(seconds: 4)),
    );
    expect(animator.moveDurationMs, 3680);
    animator.tick(start.add(const Duration(milliseconds: 7680)));
    expect(animator.position!.latitude, closeTo(17.4910, 0.00001));
    expect(animator.isMoving, isFalse);
  });

  test('stationary and jitter samples do not move the bike', () {
    final VehicleMarkerAnimator animator = VehicleMarkerAnimator();
    final DateTime now = DateTime(2026, 12, 9, 8);
    const LatLng parked = LatLng(17.49, 78.38);
    animator.ingest(
      next: parked,
      headingDegrees: 90,
      speedMps: 0,
      accuracyMeters: 8,
      now: now,
    );
    animator.ingest(
      next: const LatLng(17.49002, 78.38001),
      headingDegrees: 200,
      speedMps: 0.1,
      accuracyMeters: 12,
      now: now.add(const Duration(seconds: 4)),
    );
    expect(animator.position, parked);
    expect(animator.heading, 90);
    expect(animator.isMoving, isFalse);
  });

  test('a large GPS jump snaps instead of gliding across the city', () {
    final VehicleMarkerAnimator animator = VehicleMarkerAnimator();
    final DateTime now = DateTime(2026, 12, 9, 8);
    animator.ingest(
      next: const LatLng(17.49, 78.38),
      headingDegrees: 0,
      speedMps: 1,
      accuracyMeters: 5,
      now: now,
    );
    animator.ingest(
      next: const LatLng(17.52, 78.38),
      headingDegrees: 10,
      speedMps: 8,
      accuracyMeters: 5,
      now: now,
    );
    expect(animator.position!.latitude, closeTo(17.52, 0.0001));
    expect(animator.isMoving, isFalse);
  });

  test('a new sample continues from the rendered position', () {
    final VehicleMarkerAnimator animator = VehicleMarkerAnimator();
    final DateTime start = DateTime(2026, 12, 9, 8);
    animator.ingest(
      next: const LatLng(17.4900, 78.38),
      headingDegrees: 0,
      speedMps: 0,
      accuracyMeters: 5,
      now: start,
    );
    animator.ingest(
      next: const LatLng(17.4910, 78.38),
      headingDegrees: 0,
      speedMps: 5,
      accuracyMeters: 5,
      now: start,
    );
    animator.tick(start.add(const Duration(milliseconds: 1900)));
    final double mid = animator.position!.latitude;
    animator.ingest(
      next: const LatLng(17.4920, 78.38),
      headingDegrees: 0,
      speedMps: 5,
      accuracyMeters: 5,
      now: start.add(const Duration(milliseconds: 1900)),
    );
    animator.tick(start.add(const Duration(milliseconds: 1900)));
    expect(animator.position!.latitude, closeTo(mid, 0.00001));
  });

  test('completed route stays gone when GPS jitters backward', () {
    final RouteProgressTracker tracker = RouteProgressTracker();
    const List<LatLng> route = [
      LatLng(17.4900, 78.38),
      LatLng(17.4910, 78.38),
      LatLng(17.4920, 78.38),
    ];
    final RouteSlice forward = tracker.project(const LatLng(17.4910, 78.38), route);
    final double after = forward.remainingMeters;
    final RouteSlice jitter = tracker.project(const LatLng(17.4902, 78.38), route);
    expect(jitter.remainingMeters, lessThanOrEqualTo(after + 1));
    expect(tracker.consumedMeters, greaterThan(50));
  });

  test('a point far off the road does not erase the route', () {
    final RouteProgressTracker tracker = RouteProgressTracker();
    const List<LatLng> route = [
      LatLng(17.4900, 78.38),
      LatLng(17.4920, 78.38),
    ];
    tracker.project(const LatLng(17.4902, 78.38), route);
    final double consumed = tracker.consumedMeters;
    final RouteSlice off = tracker.project(const LatLng(17.4902, 78.389), route);
    expect(off.deviated, isTrue);
    expect(tracker.consumedMeters, consumed);
  });

  test('the bike stays on the road through a corner', () {
    final TrackingSession session = TrackingSession();
    final DateTime start = DateTime(2026, 12, 9, 8);
    const List<LatLng> route = [
      LatLng(17.4900, 78.3800),
      LatLng(17.4900, 78.3810),
      LatLng(17.4910, 78.3810),
    ];
    session.setRoute(route);
    session.ingest(
      next: route.first,
      headingDegrees: 90,
      speedMps: 0,
      accuracyMeters: 5,
      now: start,
    );
    session.ingest(
      next: route.last,
      headingDegrees: 0,
      speedMps: 6,
      accuracyMeters: 5,
      now: start,
    );
    session.tick(start.add(const Duration(milliseconds: 1900)));
    final LatLng at = session.position!;
    final double offCorner = (at.latitude - 17.4905).abs() +
        (at.longitude - 78.3805).abs();
    final double offRoad = (at.latitude - 17.4900).abs() +
        (at.longitude - 78.3810).abs();
    expect(offRoad, lessThan(offCorner));
  });

  test('route reduction follows the bike animation', () {
    final TrackingSession session = TrackingSession();
    final DateTime start = DateTime(2026, 12, 9, 8);
    const List<LatLng> route = [
      LatLng(17.4900, 78.38),
      LatLng(17.4920, 78.38),
    ];
    session.setRoute(route);
    session.ingest(
      next: const LatLng(17.4900, 78.38),
      headingDegrees: 0,
      speedMps: 0,
      accuracyMeters: 5,
      now: start,
    );
    final double full = session.remainingMeters;
    session.ingest(
      next: const LatLng(17.4910, 78.38),
      headingDegrees: 0,
      speedMps: 4,
      accuracyMeters: 5,
      now: start,
    );
    session.tick(start.add(const Duration(milliseconds: 1900)));
    expect(session.remainingMeters, lessThan(full));
    expect(session.remainingMeters, greaterThan(full * 0.4));
  });

  test('remaining route bounds include the captain and the current stop', () {
    expect(MapAnimationConfig.cameraTilt, 0);
    expect(MapAnimationConfig.routeFramePadding, 24);
    expect(TrackingCamera.boundsPaddingPx, 24);
    expect(MapAnimationConfig.bikeMoveMs, 3800);
    expect(MapAnimationConfig.rotationMs, 500);
    expect(MapAnimationConfig.cameraTransitionMs, 800);
    expect(MapAnimationConfig.routeWidth, 7);
    const LatLng captain = LatLng(17.50, 78.38);
    const LatLng pickup = LatLng(17.49, 78.37);
    const LatLng destination = LatLng(17.60, 78.50);
    const List<LatLng> remaining = <LatLng>[
      LatLng(17.50, 78.38),
      LatLng(17.51, 78.39),
    ];
    final List<LatLng> beforeStart = TrackingCamera.framePoints(
      captain: captain,
      remaining: remaining,
      rideStarted: false,
      pickup: pickup,
      destination: destination,
    );
    expect(beforeStart, contains(pickup));
    expect(beforeStart.contains(destination), isFalse);
    final List<LatLng> duringRide = TrackingCamera.framePoints(
      captain: captain,
      remaining: remaining,
      rideStarted: true,
      pickup: pickup,
      destination: destination,
    );
    expect(duringRide.contains(pickup), isFalse);
    expect(duringRide, contains(destination));
    final bounds = TrackingCamera.boundsFor(beforeStart);
    expect(bounds, isNotNull);
    expect(bounds!.south, lessThanOrEqualTo(pickup.latitude));
    expect(bounds.north, greaterThanOrEqualTo(17.51));
    final TrackingRouteBounds wide = TrackingCamera.boundsFor(const <LatLng>[
      LatLng(17.40, 78.30),
      LatLng(17.55, 78.45),
    ])!;
    final TrackingRouteBounds tight = TrackingCamera.boundsFor(const <LatLng>[
      LatLng(17.48, 78.38),
      LatLng(17.49, 78.39),
    ])!;
    expect(TrackingCamera.shortened(wide, tight), isTrue);
  });

  test('follow target sits ahead of the bike and keeps the overview zoom', () {
    const LatLng bike = LatLng(17.50, 78.38);
    final LatLng ahead = TrackingCamera.followTarget(
      bike: bike,
      bearingDegrees: 0,
      zoom: 15,
      visibleHeightPx: 500,
    );
    expect(ahead.latitude, greaterThan(bike.latitude));
    expect((ahead.longitude - bike.longitude).abs(), lessThan(0.0002));
    final LiveFollowCamera camera = LiveFollowCamera();
    camera.noteMovement(true);
    expect(camera.canBegin(overviewFramed: true), isFalse);
    camera.lockZoom(15);
    expect(camera.canBegin(overviewFramed: false), isFalse);
    expect(camera.canBegin(overviewFramed: true), isTrue);
    expect(camera.acceptsBoundsFit(), isTrue);
    camera.begin();
    camera.lockZoom(11);
    expect(camera.lockedZoom, 15);
    expect(camera.acceptsBoundsFit(), isFalse);
    final DateTime start = DateTime(2026, 12, 10, 10);
    final FollowCameraFrame? frame = camera.frame(
      bike: bike,
      heading: 0,
      moving: true,
      now: start,
      visibleHeightPx: 500,
      force: true,
    );
    expect(frame, isNotNull);
    expect(frame!.zoom, 15);
    expect(frame.bearing, 0);
    expect(frame.target.latitude, greaterThan(bike.latitude));
  });

  test('camera bearing takes the short turn and will not spin 180 degrees', () {
    final LiveFollowCamera camera = LiveFollowCamera();
    camera.noteMovement(true);
    camera.lockZoom(15);
    camera.begin();
    final DateTime start = DateTime(2026, 12, 10, 10);
    const LatLng bike = LatLng(17.50, 78.38);
    final FollowCameraFrame? acrossNorth = camera.frame(
      bike: bike,
      heading: 350,
      moving: true,
      now: start,
      visibleHeightPx: 500,
      force: true,
    );
    expect(acrossNorth!.bearing, 350);
    expect(
      camera.frame(
        bike: bike,
        heading: 10,
        moving: true,
        now: start.add(const Duration(milliseconds: 100)),
        visibleHeightPx: 500,
      ),
      isNull,
    );
    final FollowCameraFrame? shortTurn = camera.frame(
      bike: bike,
      heading: 10,
      moving: true,
      now: start.add(const Duration(milliseconds: 900)),
      visibleHeightPx: 500,
    );
    expect(shortTurn!.bearing, 10);

    final LiveFollowCamera turning = LiveFollowCamera();
    turning.noteMovement(true);
    turning.lockZoom(15);
    turning.begin();
    final FollowCameraFrame? first = turning.frame(
      bike: bike,
      heading: 180,
      moving: true,
      now: start,
      visibleHeightPx: 500,
      force: true,
    );
    expect(first!.bearing, MapAnimationConfig.maxCameraBearingStep);
    final FollowCameraFrame? second = turning.frame(
      bike: bike,
      heading: 180,
      moving: true,
      now: start.add(const Duration(milliseconds: 900)),
      visibleHeightPx: 500,
    );
    expect(second!.bearing, MapAnimationConfig.maxCameraBearingStep * 2);
    expect(second.bearing, lessThan(180));
  });

  test('a parked captain does not rotate the map', () {
    final LiveFollowCamera camera = LiveFollowCamera();
    camera.lockZoom(15);
    camera.begin();
    final FollowCameraFrame? frame = camera.frame(
      bike: const LatLng(17.50, 78.38),
      heading: 80,
      moving: false,
      now: DateTime(2026, 12, 10, 10),
      visibleHeightPx: 500,
      force: true,
    );
    expect(frame!.bearing, 0);
    expect(camera.recenterResumesFollow(), isFalse);
  });
}
