import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gmaps;
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_shadows.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/app_logger.dart';
import '../../map_motion/live_camera_session.dart';
import '../../map_motion/live_follow_camera.dart';
import '../../map_motion/map_animation_config.dart';
import '../../map_motion/tracking_camera.dart';
import '../../map_motion/tracking_session.dart';
import '../../models/lat_lng.dart';
import '../../models/map_camera.dart';
import '../../models/place_location.dart';
import 'map_marker_icons.dart';
import 'map_vehicle_kind.dart';

class GoogleMapView extends StatefulWidget {
  const GoogleMapView({
    super.key,
    required this.camera,
    required this.onCameraChanged,
    this.pickup,
    this.destination,
    this.stops = const [],
    this.route = const [],
    this.pinPosition,
    this.driverPosition,
    this.driverHeadingDegrees,
    this.driverSpeedMps = 0,
    this.driverAccuracyMeters = 12,
    this.vehicleKind = MapVehicleKind.bike,
    this.smoothDriverMotion = false,
    this.trimTraveledRoute = false,
    this.fitPadding = 72,
    this.followEpoch = 0,
    this.mapPadding = EdgeInsets.zero,
    this.visibleMapHeight = 520,
    this.rideStarted = false,
    this.cameraStage,
    this.onMapTap,
    this.onRecenter,
    this.onCameraIdle,
    this.interactive = true,
    this.showRecenterButton = true,
    this.myLocationEnabled = true,
    this.centerPinMode = false,
    this.fitRoute = true,
    this.followDriver = false,
    this.routeColor,
  });

  final MapCamera camera;
  final ValueChanged<MapCamera> onCameraChanged;
  final PlaceLocation? pickup;
  final PlaceLocation? destination;
  final List<PlaceLocation> stops;
  final List<LatLng> route;
  final LatLng? pinPosition;
  final LatLng? driverPosition;
  final double? driverHeadingDegrees;
  final double driverSpeedMps;
  final double driverAccuracyMeters;
  final MapVehicleKind vehicleKind;

  /// Glide the captain between GPS fixes. Off for home, search, and booking maps.
  final bool smoothDriverMotion;

  /// Shorten the drawn route behind the captain. The original [route] is kept.
  final bool trimTraveledRoute;
  final double fitPadding;

  /// Increments when Locate Partner should resume follow and focus the captain.
  final int followEpoch;

  /// Insets the live camera so the captain stays in the area not covered by the sheet.
  final EdgeInsets mapPadding;

  /// Height of the map that is not covered by the header or bottom sheet.
  final double visibleMapHeight;

  /// After the customer is picked up, frame the destination instead of pickup.
  final bool rideStarted;

  /// Changes when the ride stage changes so the remaining route is framed once.
  final Object? cameraStage;
  final ValueChanged<LatLng>? onMapTap;
  final VoidCallback? onRecenter;
  final VoidCallback? onCameraIdle;
  final bool interactive;
  final bool showRecenterButton;
  final bool myLocationEnabled;
  final bool centerPinMode;
  final bool fitRoute;
  final bool followDriver;

  /// Optional override; backend order routes use `#2563EB`.
  final Color? routeColor;

  @override
  State<GoogleMapView> createState() => _GoogleMapViewState();
}

class _GoogleMapViewState extends State<GoogleMapView>
    with TickerProviderStateMixin {
  gmaps.GoogleMapController? _controller;
  bool _updatingFromParent = false;
  bool _gestureActive = false;
  bool _mapReady = false;
  bool _mapTimedOut = false;
  List<LatLng> _lastFittedRoute = const [];
  final TrackingSession _motion = TrackingSession();
  Ticker? _motionTicker;
  bool _userExploring = false;
  bool _focusedDriver = false;
  bool _cameraProgrammatic = false;
  final LiveCameraSession _cameraSession = LiveCameraSession();
  final LiveFollowCamera _follow = LiveFollowCamera();
  bool _framedCaptain = false;
  DateTime? _lastGpsAt;
  String? _fitWhenReady;
  Timer? _sheetFitTimer;
  LatLng? _renderedDriver;
  double _renderedHeading = 0;
  List<LatLng>? _renderedRoute;
  MapVehicleKind _loadedKind = MapVehicleKind.bike;
  bool _captainIconReady = false;
  gmaps.BitmapDescriptor _captainIcon = MapMarkerIcons.bikeOrFallback;
  gmaps.BitmapDescriptor _pickupIcon =
      gmaps.BitmapDescriptor.defaultMarkerWithHue(
    gmaps.BitmapDescriptor.hueAzure,
  );
  gmaps.BitmapDescriptor _dropIcon =
      gmaps.BitmapDescriptor.defaultMarkerWithHue(
    gmaps.BitmapDescriptor.hueRed,
  );

  @override
  void initState() {
    super.initState();
    _loadMarkerIcons();
    if (widget.smoothDriverMotion) {
      _motion.setRoute(widget.route);
      final LatLng? next = widget.driverPosition;
      if (next != null) {
        _motion.ingest(
          next: next,
          headingDegrees: widget.driverHeadingDegrees ?? 0,
          speedMps: widget.driverSpeedMps,
          accuracyMeters: widget.driverAccuracyMeters,
          now: DateTime.now(),
        );
        _renderedDriver = _motion.position;
        _renderedHeading = _motion.heading;
        if (widget.trimTraveledRoute) _renderedRoute = _motion.remaining;
      }
    }
    Future<void>.delayed(const Duration(seconds: 8), () {
      if (!mounted || _mapReady) return;
      setState(() => _mapTimedOut = true);
      AppLogger.e('Maps', 'GoogleMap onMapCreated never fired (8s timeout)');
    });
  }

  Future<void> _loadMarkerIcons() async {
    final List<gmaps.BitmapDescriptor> icons = await Future.wait([
      MapMarkerIcons.vehicle(widget.vehicleKind),
      MapMarkerIcons.pickup(),
      MapMarkerIcons.drop(),
    ]);
    _loadedKind = widget.vehicleKind;
    if (!mounted) return;
    setState(() {
      _captainIcon = icons[0];
      _captainIconReady = true;
      _pickupIcon = icons[1];
      _dropIcon = icons[2];
    });
  }

  gmaps.LatLng _toGoogle(LatLng point) =>
      gmaps.LatLng(point.latitude, point.longitude);

  LatLng _fromGoogle(gmaps.LatLng point) =>
      LatLng(point.latitude, point.longitude);

  Set<gmaps.Marker> get _markers {
    if (widget.centerPinMode) {
      return {};
    }

    final Set<gmaps.Marker> markers = {};

    final bool liveTracking = widget.smoothDriverMotion;
    // Live tracking draws one vehicle. The pickup circle was a second icon
    // sitting on the same route as the captain bike.
    if (!liveTracking && widget.pickup != null) {
      markers.add(
        gmaps.Marker(
          markerId: const gmaps.MarkerId('pickup'),
          position: _toGoogle(widget.pickup!.coordinates),
          icon: _pickupIcon,
          anchor: const Offset(0.5, 0.5),
          zIndexInt: 2,
          infoWindow: gmaps.InfoWindow(
            title: 'Pickup',
            snippet: widget.pickup!.name,
          ),
        ),
      );
    }

    if (!liveTracking) {
      for (var i = 0; i < widget.stops.length; i++) {
        final PlaceLocation stop = widget.stops[i];
        markers.add(
          gmaps.Marker(
            markerId: gmaps.MarkerId('stop_$i'),
            position: _toGoogle(stop.coordinates),
            icon: _pickupIcon,
            anchor: const Offset(0.5, 0.5),
            zIndexInt: 3,
            infoWindow:
                gmaps.InfoWindow(title: 'Stop ${i + 1}', snippet: stop.name),
          ),
        );
      }
    }

    if ((!liveTracking || widget.rideStarted) && widget.destination != null) {
      markers.add(
        gmaps.Marker(
          markerId: const gmaps.MarkerId('destination'),
          position: _toGoogle(widget.destination!.coordinates),
          icon: _dropIcon,
          anchor: const Offset(0.5, 0.92),
          zIndexInt: 4,
          infoWindow: gmaps.InfoWindow(
            title: 'Destination',
            snippet: widget.destination!.name,
          ),
        ),
      );
    }

    if (!liveTracking && widget.pinPosition != null) {
      markers.add(
        gmaps.Marker(
          markerId: const gmaps.MarkerId('pin'),
          position: _toGoogle(widget.pinPosition!),
          infoWindow: const gmaps.InfoWindow(title: 'Selected location'),
        ),
      );
    }

    final LatLng? driver = widget.smoothDriverMotion
        ? (_renderedDriver ?? widget.driverPosition)
        : widget.driverPosition;
    if (driver != null && (!liveTracking || _captainIconReady)) {
      markers.add(
        gmaps.Marker(
          markerId: const gmaps.MarkerId('captain_bike'),
          position: _toGoogle(driver),
          // Geographic heading. The follow camera uses the same heading as
          // its bearing, so the nose stays pointed up the road.
          rotation: widget.smoothDriverMotion
              ? _renderedHeading
              : (widget.driverHeadingDegrees ?? 0),
          flat: true,
          anchor: const Offset(0.5, 0.5),
          icon: _captainIcon,
          infoWindow: const gmaps.InfoWindow(title: 'Partner bike'),
          zIndexInt: 20,
          consumeTapEvents: true,
        ),
      );
    }

    final Set<String> seenIds = <String>{};
    for (final gmaps.Marker marker in markers) {
      if (!seenIds.add(marker.markerId.value)) {
        AppLogger.i(
          'Camera',
          'duplicate marker id=${marker.markerId.value} count=${markers.length}',
        );
      }
    }
    return markers;
  }

  Set<gmaps.Polyline> get _polylines {
    final List<LatLng> points = widget.smoothDriverMotion &&
            widget.trimTraveledRoute &&
            _renderedRoute != null
        ? _renderedRoute!
        : widget.route;
    if (points.length < 2) return {};
    final List<gmaps.LatLng> google = points.map(_toGoogle).toList();
    final Color color = widget.routeColor ??
        (widget.smoothDriverMotion
            ? const Color(0xFF2563EB)
            : AppColors.primary);
    if (!widget.smoothDriverMotion) {
      return {
        gmaps.Polyline(
          polylineId: const gmaps.PolylineId('route'),
          points: google,
          color: color,
          width: 7,
          geodesic: true,
          startCap: gmaps.Cap.roundCap,
          endCap: gmaps.Cap.roundCap,
          jointType: gmaps.JointType.round,
        ),
      };
    }
    return {
      gmaps.Polyline(
        polylineId: const gmaps.PolylineId('route_outline'),
        points: google,
        color: const Color(0x6616325A),
        width: MapAnimationConfig.routeOutlineWidth,
        geodesic: true,
        startCap: gmaps.Cap.roundCap,
        endCap: gmaps.Cap.roundCap,
        jointType: gmaps.JointType.round,
        zIndex: 1,
      ),
      gmaps.Polyline(
        polylineId: const gmaps.PolylineId('route'),
        points: google,
        color: color,
        width: MapAnimationConfig.routeWidth,
        geodesic: true,
        startCap: gmaps.Cap.roundCap,
        endCap: gmaps.Cap.roundCap,
        jointType: gmaps.JointType.round,
        zIndex: 2,
      ),
    };
  }

  @override
  void didUpdateWidget(covariant GoogleMapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.vehicleKind != _loadedKind) {
      _loadMarkerIcons();
    }
    if (widget.smoothDriverMotion) {
      if (widget.followEpoch != oldWidget.followEpoch &&
          widget.followEpoch > 0) {
        _userExploring = false;
        if (_follow.recenterResumesFollow()) {
          _scheduleFollow(force: true);
        } else {
          _scheduleRouteFit('recenter', force: true);
        }
      }
      if (widget.cameraStage != oldWidget.cameraStage &&
          oldWidget.cameraStage != null) {
        _scheduleRouteFit('stage');
      }
      final bool routeChanged = !_sameRoute(oldWidget.route, widget.route);
      if (routeChanged && widget.route.length >= 2) {
        _framedCaptain = false;
        _scheduleRouteFit('route-ready');
      }
      if ((widget.visibleMapHeight - oldWidget.visibleMapHeight).abs() > 36 ||
          widget.mapPadding != oldWidget.mapPadding &&
              (widget.mapPadding.bottom - oldWidget.mapPadding.bottom).abs() >
                  24) {
        _sheetFitTimer?.cancel();
        _sheetFitTimer = Timer(const Duration(milliseconds: 320), () {
          if (!mounted) return;
          _scheduleRouteFit('sheet-settled');
        });
      }
      _onSmoothDriverUpdate(oldWidget);
      return;
    }
    if (_motionTicker?.isActive ?? false) {
      _motionTicker!.stop();
      _motion.stop();
    }
    if (widget.driverPosition != null &&
        widget.driverPosition != oldWidget.driverPosition) {
      AppLogger.i(
        'Maps',
        'BIKE MOVE → lat=${widget.driverPosition!.latitude} '
        'lng=${widget.driverPosition!.longitude} '
        'heading=${widget.driverHeadingDegrees ?? 0}',
      );
    }
    if (widget.followDriver &&
        widget.driverPosition != null &&
        widget.driverPosition != oldWidget.driverPosition &&
        !_gestureActive) {
      // Move the camera to the bike but keep the user's pinch zoom.
      _panTo(widget.driverPosition!);
      return;
    }

    final bool routeChanged = !_sameRoute(oldWidget.route, widget.route);
    final bool cameraChanged =
        oldWidget.camera.center != widget.camera.center ||
            oldWidget.camera.zoom != widget.camera.zoom;

    if (widget.fitRoute &&
        !widget.followDriver &&
        widget.route.length >= 2 &&
        (routeChanged || !_sameRoute(_lastFittedRoute, widget.route))) {
      _fitRoute(widget.route);
    } else if (!widget.centerPinMode &&
        !widget.followDriver &&
        cameraChanged &&
        widget.route.length < 2) {
      _animateTo(widget.camera);
    } else if (!widget.followDriver &&
        cameraChanged &&
        widget.route.length >= 2 &&
        !widget.fitRoute) {
      _animateTo(widget.camera);
    }
  }

  bool _sameRoute(List<LatLng> a, List<LatLng> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  Future<void> _panTo(LatLng target) async {
    final gmaps.GoogleMapController? controller = _controller;
    if (controller == null || _gestureActive) return;
    await _animateCamera(
      'pan-to-driver',
      gmaps.CameraUpdate.newLatLng(_toGoogle(target)),
    );
  }

  Future<void> _animateTo(MapCamera camera) async {
    final gmaps.GoogleMapController? controller = _controller;
    if (controller == null) return;
    await _animateCamera(
      'animate-to-camera',
      gmaps.CameraUpdate.newCameraPosition(
        gmaps.CameraPosition(
          target: _toGoogle(camera.center),
          zoom: camera.zoom,
          tilt: 0,
          bearing: 0,
        ),
      ),
    );
  }

  Future<void> _fitRoute(List<LatLng> points) async {
    final gmaps.GoogleMapController? controller = _controller;
    if (controller == null || points.length < 2) return;
    _lastFittedRoute = List<LatLng>.from(points);
    double minLat = points.first.latitude;
    double maxLat = points.first.latitude;
    double minLng = points.first.longitude;
    double maxLng = points.first.longitude;
    for (final LatLng p in points) {
      minLat = minLat < p.latitude ? minLat : p.latitude;
      maxLat = maxLat > p.latitude ? maxLat : p.latitude;
      minLng = minLng < p.longitude ? minLng : p.longitude;
      maxLng = maxLng > p.longitude ? maxLng : p.longitude;
    }
    await _animateCamera(
      'fit-route',
      gmaps.CameraUpdate.newLatLngBounds(
        gmaps.LatLngBounds(
          southwest: gmaps.LatLng(minLat, minLng),
          northeast: gmaps.LatLng(maxLat, maxLng),
        ),
        widget.fitPadding,
      ),
    );
  }

  void _onSmoothDriverUpdate(GoogleMapView oldWidget) {
    final bool routeChanged = !_sameRoute(oldWidget.route, widget.route);
    if (routeChanged) _motion.setRoute(widget.route);
    final bool driverChanged = widget.driverPosition != oldWidget.driverPosition ||
        widget.driverHeadingDegrees != oldWidget.driverHeadingDegrees ||
        widget.driverSpeedMps != oldWidget.driverSpeedMps;
    final LatLng? next = widget.driverPosition;
    if (next != null && (driverChanged || _renderedDriver == null)) {
      final DateTime sampleAt = DateTime.now();
      final int? gapMs = _lastGpsAt == null
          ? null
          : sampleAt.difference(_lastGpsAt!).inMilliseconds;
      AppLogger.i(
        'Camera',
        'gps interval=${gapMs ?? -1}ms '
        'prev=${_fmt(_motion.position)} '
        'next=${next.latitude.toStringAsFixed(5)},${next.longitude.toStringAsFixed(5)} '
        'heading=${widget.driverHeadingDegrees ?? 0}',
      );
      _lastGpsAt = sampleAt;
      _motion.ingest(
        next: next,
        headingDegrees: widget.driverHeadingDegrees ?? 0,
        speedMps: widget.driverSpeedMps,
        accuracyMeters: widget.driverAccuracyMeters,
        now: DateTime.now(),
      );
      _renderedDriver = _motion.position;
      _renderedHeading = _motion.heading;
      AppLogger.i(
        'Camera',
        'marker=${_fmt(_motion.position)} '
        'durationMs=${_motion.animator.moveDurationMs} '
        'heading=${_motion.heading.toStringAsFixed(1)}',
      );
      if (widget.trimTraveledRoute) _renderedRoute = _motion.remaining;
      _motionTicker ??= createTicker(_onMotionTick);
      if (_motion.animating && !_motionTicker!.isActive) {
        _motionTicker!.start();
      }
      _follow.noteMovement(_motion.closeFollow);
      final bool firstFix = _renderedDriver != null && !_focusedDriver;
      if (firstFix && widget.followDriver && !_framedCaptain) {
        _focusedDriver = true;
        _scheduleRouteFit('initial-snapshot');
      } else if (driverChanged) {
        _focusedDriver = true;
        AppLogger.i(
          'Camera',
          'skip source=gps reason='
          '${_follow.mode == RideCameraMode.follow ? 'follow-zoom-held' : 'overview-held'} '
          'marker=${_fmt(_motion.position)} '
          'durationMs=${_motion.animator.moveDurationMs}',
        );
      }
      _considerFollow();
    } else if (routeChanged && widget.trimTraveledRoute) {
      _renderedRoute = _motion.remaining;
    }
    if (_fitWhenReady != null && _controller != null) {
      final String waiting = _fitWhenReady!;
      _fitWhenReady = null;
      _scheduleRouteFit(waiting);
    }
  }

  void _onMotionTick(Duration elapsed) {
    final bool changed = _motion.tick(DateTime.now());
    if (!mounted) return;
    if (changed) {
      setState(() {
        _renderedDriver = _motion.position;
        _renderedHeading = _motion.heading;
        if (widget.trimTraveledRoute) _renderedRoute = _motion.remaining;
      });
    }
    _considerFollow();
    final bool turning = _follow.needsFrame(
      heading: _renderedHeading,
      moving: _motion.animating ||
          _motion.speedMps >= MapAnimationConfig.stationarySpeedMps,
    );
    if (!_motion.animating && !turning) _motionTicker?.stop();
  }

  List<LatLng> _remainingLine() {
    if (_renderedRoute != null && _renderedRoute!.length >= 2) {
      return _renderedRoute!;
    }
    if (_motion.remaining.length >= 2) return _motion.remaining;
    return widget.trimTraveledRoute ? _motion.remaining : widget.route;
  }

  List<LatLng> _framePoints() {
    return TrackingCamera.framePoints(
      captain: _motion.position ?? widget.driverPosition,
      remaining: _remainingLine(),
      rideStarted: widget.rideStarted,
      pickup: widget.pickup?.coordinates,
      destination: widget.destination?.coordinates,
    );
  }

  void _scheduleRouteFit(String source, {bool force = false}) {
    if (!widget.smoothDriverMotion) return;
    if (!_follow.acceptsBoundsFit()) {
      AppLogger.i('Camera', 'skip source=$source reason=follow-zoom-held');
      return;
    }
    final bool queued = _cameraSession.request(
      source,
      force: force,
      userExploring: _userExploring,
    );
    if (!queued) {
      AppLogger.i('Camera', 'skip source=$source reason=manual-gesture');
      return;
    }
    AppLogger.i('Camera', 'queue source=$source force=$force');
    unawaited(_pumpRouteFit());
  }

  Future<void> _pumpRouteFit() async {
    final job = _cameraSession.take();
    if (job == null) return;
    try {
      if (job.source == 'follow') {
        await _applyFollow(force: job.force);
      } else {
        await _fitRemainingRoute(job.source);
      }
    } finally {
      _cameraSession.finish();
      if (_cameraSession.queuedSource != null && mounted) {
        await _pumpRouteFit();
      }
    }
  }

  Future<void> _fitRemainingRoute(String source) async {
    final gmaps.GoogleMapController? controller = _controller;
    final List<LatLng> points = _framePoints();
    final TrackingRouteBounds? bounds = TrackingCamera.boundsFor(points);
    if (controller == null || bounds == null) {
      _fitWhenReady = source;
      AppLogger.i(
        'Camera',
        'defer source=$source controller=${controller != null} '
        'points=${points.length}',
      );
      return;
    }
    final LatLng? captain = _motion.position ?? widget.driverPosition;
    final LatLng? pickup = widget.pickup?.coordinates;
    final Size view = context.size ?? Size.zero;
    double? zoomBefore;
    try {
      zoomBefore = await controller.getZoomLevel();
    } catch (_) {}
    if (!mounted) return;
    AppLogger.i(
      'Camera',
      'animateCamera source=$source type=newLatLngBounds '
      'requestedZoom=bounds padding=${TrackingCamera.boundsPaddingPx} '
      'zoomBefore=$zoomBefore bounds=$bounds '
      'remainingPoints=${_remainingLine().length} framePoints=${points.length} '
      'viewport=${view.width.toStringAsFixed(0)}x${view.height.toStringAsFixed(0)} '
      'visibleHeight=${widget.visibleMapHeight.toStringAsFixed(0)} '
      'sheetHeight=${widget.mapPadding.bottom.toStringAsFixed(0)} '
      'mapPadding=${widget.mapPadding} overlayOnce=true '
      'fitBox=${(view.width - widget.mapPadding.horizontal - TrackingCamera.boundsPaddingPx * 2).toStringAsFixed(0)}x'
      '${(view.height - widget.mapPadding.vertical - TrackingCamera.boundsPaddingPx * 2).toStringAsFixed(0)} '
      'tilt=0 bearing=0 '
      'captain=${_fmt(captain)} pickup=${_fmt(pickup)} '
      'captainInFrame=${captain != null} '
      'pickupInFrame=${!widget.rideStarted && pickup != null} '
      'destinationInFrame=${widget.rideStarted && widget.destination != null}',
    );
    _cameraSession.lastFit = DateTime.now();
    if (captain != null && _remainingLine().length >= 2) {
      _framedCaptain = true;
    }
    _fitWhenReady = null;
    try {
      await _animateCamera(
        source,
        gmaps.CameraUpdate.newLatLngBounds(
          gmaps.LatLngBounds(
            southwest: gmaps.LatLng(bounds.south, bounds.west),
            northeast: gmaps.LatLng(bounds.north, bounds.east),
          ),
          TrackingCamera.boundsPaddingPx,
        ),
      );
    } catch (error) {
      AppLogger.i('Camera', 'bounds fit failed source=$source error=$error');
      return;
    }
    double? zoomAfter;
    try {
      zoomAfter = await controller.getZoomLevel();
    } catch (_) {}
    AppLogger.i(
      'Camera',
      'applied source=$source zoomBefore=$zoomBefore zoomAfter=$zoomAfter '
      'requestedZoom=bounds',
    );
    if (zoomAfter != null) _follow.lockZoom(zoomAfter);
    await _logScreenPoint('captain', captain);
    await _logScreenPoint('pickup', pickup);
    _considerFollow();
  }

  void _considerFollow() {
    if (!mounted || !widget.smoothDriverMotion || _userExploring) return;
    final LatLng? bike = _renderedDriver ?? widget.driverPosition;
    if (bike == null) return;
    _follow.noteMovement(_motion.closeFollow);
    if (_follow.mode == RideCameraMode.overview) {
      if (!_follow.canBegin(overviewFramed: _framedCaptain)) return;
      if (!_canQueueFollow()) return;
      _follow.begin();
      AppLogger.i(
        'Camera',
        'mode=follow zoom=${_follow.lockedZoom} '
        'heading=${_renderedHeading.toStringAsFixed(1)}',
      );
      _scheduleFollow(force: true);
      return;
    }
    if (!_follow.due(DateTime.now())) return;
    _scheduleFollow(force: false);
  }

  bool _canQueueFollow() {
    final String? queued = _cameraSession.queuedSource;
    return queued == null || queued == 'follow';
  }

  void _scheduleFollow({required bool force}) {
    if (_userExploring && !force) return;
    if (!_canQueueFollow() && _cameraSession.queuedSource != 'follow') return;
    final bool queued = _cameraSession.request(
      'follow',
      force: force,
      userExploring: false,
    );
    if (!queued || _cameraSession.busy) return;
    unawaited(_pumpRouteFit());
  }

  Future<void> _applyFollow({required bool force}) async {
    final gmaps.GoogleMapController? controller = _controller;
    final LatLng? bike = _renderedDriver ?? widget.driverPosition;
    if (controller == null || bike == null) return;
    final double visible = widget.visibleMapHeight > 80
        ? widget.visibleMapHeight
        : (context.size?.height ?? 480) - widget.mapPadding.vertical;
    final FollowCameraFrame? frame = _follow.frame(
      bike: bike,
      heading: _renderedHeading,
      moving: _motion.animating ||
          _motion.speedMps >= MapAnimationConfig.stationarySpeedMps,
      now: DateTime.now(),
      visibleHeightPx: visible,
      force: force,
    );
    if (frame == null) return;
    AppLogger.i(
      'Camera',
      'animateCamera source=follow type=newCameraPosition '
      'zoom=${frame.zoom.toStringAsFixed(2)} '
      'bearing=${frame.bearing.toStringAsFixed(1)} '
      'target=${_fmt(frame.target)} bike=${_fmt(bike)} '
      'tilt=0 durationMs=${_motion.animator.moveDurationMs}',
    );
    await _animateCamera(
      'follow',
      gmaps.CameraUpdate.newCameraPosition(
        gmaps.CameraPosition(
          target: _toGoogle(frame.target),
          zoom: frame.zoom,
          tilt: MapAnimationConfig.cameraTilt,
          bearing: frame.bearing,
        ),
      ),
    );
  }

  Future<void> _logScreenPoint(String label, LatLng? point) async {
    final gmaps.GoogleMapController? controller = _controller;
    if (controller == null || point == null || !mounted) return;
    final Size view = context.size ?? Size.zero;
    try {
      final gmaps.ScreenCoordinate screen =
          await controller.getScreenCoordinate(_toGoogle(point));
      AppLogger.i(
        'Camera',
        '$label screenX=${screen.x} screenY=${screen.y} '
        'view=${view.width.toStringAsFixed(0)}x${view.height.toStringAsFixed(0)} '
        'padding=${widget.mapPadding}',
      );
    } catch (error) {
      AppLogger.i('Camera', '$label screen lookup failed $error');
    }
  }

  String _fmt(LatLng? point) {
    if (point == null) return 'none';
    return '${point.latitude.toStringAsFixed(5)},${point.longitude.toStringAsFixed(5)}';
  }

  Future<void> _animateCamera(String source, gmaps.CameraUpdate update) async {
    final gmaps.GoogleMapController? controller = _controller;
    if (controller == null) return;
    AppLogger.i('Camera', 'animateCamera dispatch source=$source');
    _cameraProgrammatic = true;
    _updatingFromParent = true;
    await controller.animateCamera(update);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        gmaps.GoogleMap(
          initialCameraPosition: gmaps.CameraPosition(
            target: _toGoogle(widget.camera.center),
            zoom: widget.camera.zoom,
            tilt: 0,
            bearing: 0,
          ),
          padding: widget.mapPadding,
          mapType: gmaps.MapType.normal,
          markers: _markers,
          polylines: _polylines,
          myLocationEnabled: widget.myLocationEnabled,
          myLocationButtonEnabled: false,
          zoomControlsEnabled: true,
          minMaxZoomPreference: const gmaps.MinMaxZoomPreference(3, 21),
          compassEnabled: false,
          mapToolbarEnabled: false,
          liteModeEnabled: false,
          buildingsEnabled: true,
          trafficEnabled: false,
          scrollGesturesEnabled: widget.interactive,
          zoomGesturesEnabled: widget.interactive,
          rotateGesturesEnabled: widget.interactive,
          tiltGesturesEnabled: false,
          // Avoid custom styles until Cloud Map ID is configured — empty/invalid
          // styles are a common cause of blank grey maps.
          style: null,
          onMapCreated: (controller) async {
            _controller = controller;
            AppLogger.i(
              'Maps',
              'onMapCreated routePoints=${widget.route.length} '
              'camera=${widget.camera.center.latitude},${widget.camera.center.longitude}',
            );
            if (mounted) {
              setState(() {
                _mapReady = true;
                _mapTimedOut = false;
              });
            }
            // Let the platform view attach before fitting bounds (Vivo/OEM fix).
            await Future<void>.delayed(const Duration(milliseconds: 350));
            if (!mounted) return;
            if (widget.smoothDriverMotion) {
              _scheduleRouteFit('map-open', force: true);
            } else if (widget.fitRoute && widget.route.length >= 2) {
              await _fitRoute(widget.route);
              AppLogger.i('Maps', 'fitRoute applied points=${widget.route.length}');
            } else {
              await _animateTo(widget.camera);
            }
          },
          onTap: widget.onMapTap == null
              ? null
              : (gmaps.LatLng position) {
                  widget.onMapTap!(_fromGoogle(position));
                },
          onCameraMoveStarted: () {
            if (_cameraProgrammatic || _updatingFromParent) return;
            _gestureActive = true;
            if (widget.smoothDriverMotion) _userExploring = true;
          },
          onCameraMove: (gmaps.CameraPosition position) {
            if (_cameraProgrammatic || _updatingFromParent) return;
            _gestureActive = true;
            widget.onCameraChanged(
              MapCamera(
                center: _fromGoogle(position.target),
                zoom: position.zoom,
              ),
            );
          },
          onCameraIdle: () {
            _gestureActive = false;
            _cameraProgrammatic = false;
            _updatingFromParent = false;
            widget.onCameraIdle?.call();
          },
        ),
        if (!_mapReady && !_mapTimedOut)
          const ColoredBox(
            color: Color(0xFFF0F1F6),
            child: Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          ),
        if (_mapTimedOut && !_mapReady)
          const ColoredBox(
            color: Color(0xFFF0F1F6),
            child: Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          ),
        if (widget.centerPinMode)
          const IgnorePointer(
            child: Center(
              child: Padding(
                padding: EdgeInsets.only(bottom: 36),
                child: Icon(
                  Icons.location_on_rounded,
                  size: 48,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
        if (widget.showRecenterButton)
          Positioned(
            right: AppSpacing.lg,
            bottom: AppSpacing.lg,
            child: Material(
              color: Theme.of(context).colorScheme.surface,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () {
                  if (widget.smoothDriverMotion) return;
                  widget.onRecenter?.call();
                },
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: AppShadows.soft,
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Icon(
                    Icons.my_location_rounded,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  @override
  void dispose() {
    _sheetFitTimer?.cancel();
    _motionTicker?.dispose();
    _motion.stop();
    _controller = null;
    super.dispose();
  }
}
