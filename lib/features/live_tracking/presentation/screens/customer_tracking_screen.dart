import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gmaps;
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/utils/app_logger.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/map_motion/live_camera_session.dart';
import '../../../../shared/map_motion/live_follow_camera.dart';
import '../../../../shared/map_motion/map_animation_config.dart';
import '../../../../shared/map_motion/tracking_camera.dart';
import '../../../../shared/map_motion/tracking_session.dart';
import '../../../../shared/models/lat_lng.dart';
import '../../../../shared/widgets/map/map_marker_icons.dart';
import '../../domain/tracking_models.dart';
import '../bloc/order_tracking_bloc.dart';

/// Live Trackzen order map: pickup, drop, animated partner, and road route.
class CustomerTrackingScreen extends StatelessWidget {
  const CustomerTrackingScreen({
    super.key,
    required this.baseUrl,
    required this.orderId,
  });

  final String baseUrl;
  final String orderId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<OrderTrackingBloc>()
        ..add(
          OrderTrackingStarted(baseUrl: baseUrl, orderId: orderId),
        ),
      child: const _TrackingView(),
    );
  }
}

class _TrackingView extends StatefulWidget {
  const _TrackingView();

  @override
  State<_TrackingView> createState() => _TrackingViewState();
}

class _TrackingViewState extends State<_TrackingView>
    with TickerProviderStateMixin {
  final Completer<gmaps.GoogleMapController> _mapReady =
      Completer<gmaps.GoogleMapController>();
  gmaps.GoogleMapController? _map;
  bool _partnerIconReady = false;
  gmaps.BitmapDescriptor _partnerIcon = MapMarkerIcons.bikeOrFallback;
  gmaps.BitmapDescriptor _pickupIcon =
      gmaps.BitmapDescriptor.defaultMarkerWithHue(
    gmaps.BitmapDescriptor.hueGreen,
  );
  gmaps.BitmapDescriptor _dropIcon =
      gmaps.BitmapDescriptor.defaultMarkerWithHue(
    gmaps.BitmapDescriptor.hueRed,
  );

  final TrackingSession _motion = TrackingSession();
  Ticker? _motionTicker;
  bool _following = true;
  bool _programmatic = false;
  bool _fittedOnce = false;
  double _extent = 0.28;
  double _visibleHeight = 520;
  EdgeInsets _overlayPadding = EdgeInsets.zero;
  final DraggableScrollableController _sheet = DraggableScrollableController();
  final GlobalKey _headerKey = GlobalKey();
  final GlobalKey _etaKey = GlobalKey();
  final GlobalKey _recenterKey = GlobalKey();
  final GlobalKey _sheetKey = GlobalKey();
  final LiveCameraSession _cameraSession = LiveCameraSession();
  final LiveFollowCamera _follow = LiveFollowCamera();
  bool _framedCaptain = false;
  DateTime? _lastGpsAt;
  String? _fitWhenReady;
  String? _seenStatus;
  Timer? _paddingTimer;
  Timer? _sheetFitTimer;

  static const LatLng _fallback = LatLng(17.4981, 78.3803);

  @override
  void initState() {
    super.initState();
    _sheet.addListener(_onSheetMoved);
    Future.wait([
      MapMarkerIcons.bike(),
      MapMarkerIcons.pickup(),
      MapMarkerIcons.drop(),
    ]).then((icons) {
      if (!mounted) return;
      setState(() {
        _partnerIcon = icons[0];
        _partnerIconReady = true;
        _pickupIcon = icons[1];
        _dropIcon = icons[2];
      });
    });
  }

  void _onSheetMoved() {
    if (!_sheet.isAttached) return;
    final double next = _sheet.size;
    if ((next - _extent).abs() < 0.012) return;
    _extent = next;
    _paddingTimer?.cancel();
    _paddingTimer = Timer(const Duration(milliseconds: 90), () {
      if (mounted) setState(() {});
    });
    _sheetFitTimer?.cancel();
    _sheetFitTimer = Timer(const Duration(milliseconds: 320), () {
      if (mounted) _scheduleRouteFit('sheet-settled');
    });
  }

  @override
  void dispose() {
    _paddingTimer?.cancel();
    _sheetFitTimer?.cancel();
    _sheet.removeListener(_onSheetMoved);
    _sheet.dispose();
    _motionTicker?.dispose();
    _motion.stop();
    _map?.dispose();
    super.dispose();
  }

  void _placePartner(OrderTrackingState state, PartnerLocation location) {
    _motion.setRoute(state.route?.points ?? const []);
    final LatLng next = location.coordinates;
    AppLogger.i(
      'Track',
      'BIKE MOVE lat=${next.latitude} lng=${next.longitude} '
      'heading=${location.heading} speed=${location.speed}',
    );
    final DateTime sampleAt = DateTime.now();
    final int? gapMs = _lastGpsAt == null
        ? null
        : sampleAt.difference(_lastGpsAt!).inMilliseconds;
    final LatLng? previous = _motion.position;
    _lastGpsAt = sampleAt;
    _motion.ingest(
      next: next,
      headingDegrees: location.heading,
      speedMps: location.speed,
      accuracyMeters: location.accuracy,
      now: sampleAt,
    );
    AppLogger.i(
      'Camera',
      'gps interval=${gapMs ?? -1}ms '
      'prev=${_fmt(previous)} next=${_fmt(next)} '
      'marker=${_fmt(_motion.position)} '
      'durationMs=${_motion.animator.moveDurationMs}',
    );
    _motionTicker ??= createTicker(_onMotionTick);
    if (_motion.animating && !_motionTicker!.isActive) {
      _motionTicker!.start();
    }
    setState(() {});
    _follow.noteMovement(_motion.closeFollow);
    if (!_fittedOnce || !_framedCaptain) {
      _fittedOnce = true;
      _framedCaptain = _motion.position != null && _motion.remaining.length >= 2;
      _scheduleRouteFit('initial-snapshot');
    } else {
      AppLogger.i(
        'Camera',
        'skip source=gps reason='
        '${_follow.mode == RideCameraMode.follow ? 'follow-zoom-held' : 'overview-held'} '
        'marker=${_fmt(_motion.position)}',
      );
    }
    _considerFollow();
  }

  void _onMotionTick(Duration elapsed) {
    final bool changed = _motion.tick(DateTime.now());
    if (!mounted) return;
    if (changed) setState(() {});
    _considerFollow();
    final bool turning = _follow.needsFrame(
      heading: _motion.heading,
      moving: _motion.animating ||
          _motion.speedMps >= MapAnimationConfig.stationarySpeedMps,
    );
    if (!_motion.animating && !turning) _motionTicker?.stop();
  }

  List<LatLng> _framePoints(OrderTrackingState? state) {
    final List<LatLng> remaining = _motion.remaining.length >= 2
        ? _motion.remaining
        : (state?.route?.points ?? const <LatLng>[]);
    final bool started = _rideStarted(state?.status);
    return TrackingCamera.framePoints(
      captain: _motion.position,
      remaining: remaining,
      rideStarted: started,
      pickup: state?.source?.coordinates,
      destination: state?.destination?.coordinates,
    );
  }

  bool _rideStarted(String? status) {
    final String value = (status ?? '').toLowerCase();
    return value.contains('start') ||
        value.contains('progress') ||
        value.contains('drop') ||
        value.contains('destination');
  }

  void _scheduleRouteFit(String source, {bool force = false}) {
    if (!_follow.acceptsBoundsFit()) {
      AppLogger.i('Camera', 'skip source=$source reason=follow-zoom-held');
      return;
    }
    final bool queued = _cameraSession.request(
      source,
      force: force,
      userExploring: !_following,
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
      final OrderTrackingState? state = mounted
          ? context.read<OrderTrackingBloc>().state
          : null;
      if (job.source == 'follow') {
        await _applyFollow(force: job.force);
      } else {
        await _fitRemainingRoute(job.source, state);
      }
    } finally {
      _cameraSession.finish();
      if (_cameraSession.queuedSource != null && mounted) {
        await _pumpRouteFit();
      }
    }
  }

  Future<void> _fitRemainingRoute(
    String source,
    OrderTrackingState? state,
  ) async {
    final gmaps.GoogleMapController? map = _map;
    final List<LatLng> points = _framePoints(state);
    final TrackingRouteBounds? bounds = TrackingCamera.boundsFor(points);
    if (map == null || bounds == null) {
      _fitWhenReady = source;
      AppLogger.i(
        'Camera',
        'defer source=$source controller=${map != null} points=${points.length}',
      );
      return;
    }
    final Size view = context.size ?? Size.zero;
    final EdgeInsets padding = _mapPadding(MediaQuery.of(context));
    double? zoomBefore;
    try {
      zoomBefore = await map.getZoomLevel();
    } catch (_) {}
    if (!mounted) return;
    AppLogger.i(
      'Camera',
      'animateCamera source=$source type=newLatLngBounds '
      'requestedZoom=bounds padding=${TrackingCamera.boundsPaddingPx} '
      'zoomBefore=$zoomBefore bounds=$bounds '
      'remainingPoints=${_motion.remaining.length} framePoints=${points.length} '
      'viewport=${view.width.toStringAsFixed(0)}x${view.height.toStringAsFixed(0)} '
      'visibleHeight=${_visibleHeight.toStringAsFixed(0)} '
      'sheetHeight=${padding.bottom.toStringAsFixed(0)} '
      'mapPadding=$padding overlayOnce=true '
      'fitBox=${(view.width - padding.horizontal - TrackingCamera.boundsPaddingPx * 2).toStringAsFixed(0)}x'
      '${(view.height - padding.vertical - TrackingCamera.boundsPaddingPx * 2).toStringAsFixed(0)} '
      'tilt=0 bearing=0 '
      'captain=${_motion.position != null} '
      'pickupInFrame=${!_rideStarted(state?.status) && state?.source != null}',
    );
    _cameraSession.lastFit = DateTime.now();
    if (_motion.position != null && _motion.remaining.length >= 2) {
      _framedCaptain = true;
    }
    _fitWhenReady = null;
    _programmatic = true;
    try {
      AppLogger.i('Camera', 'animateCamera dispatch source=$source');
      await map.animateCamera(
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
      zoomAfter = await map.getZoomLevel();
    } catch (_) {}
    AppLogger.i(
      'Camera',
      'applied source=$source zoomBefore=$zoomBefore zoomAfter=$zoomAfter '
      'requestedZoom=bounds',
    );
    if (zoomAfter != null) _follow.lockZoom(zoomAfter);
    await _logScreenPoint(map, 'captain', _motion.position);
    await _logScreenPoint(map, 'pickup', state?.source?.coordinates);
    _considerFollow();
  }

  void _considerFollow() {
    if (!mounted || !_following) return;
    final LatLng? bike = _motion.position;
    if (bike == null) return;
    _follow.noteMovement(_motion.closeFollow);
    if (_follow.mode == RideCameraMode.overview) {
      if (!_follow.canBegin(overviewFramed: _framedCaptain)) return;
      if (!_canQueueFollow()) return;
      _follow.begin();
      AppLogger.i(
        'Camera',
        'mode=follow zoom=${_follow.lockedZoom} '
        'heading=${_motion.heading.toStringAsFixed(1)}',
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
    if (!_following && !force) return;
    if (!_canQueueFollow()) return;
    final bool queued = _cameraSession.request(
      'follow',
      force: force,
      userExploring: false,
    );
    if (!queued || _cameraSession.busy) return;
    unawaited(_pumpRouteFit());
  }

  Future<void> _applyFollow({required bool force}) async {
    final gmaps.GoogleMapController? map = _map;
    final LatLng? bike = _motion.position;
    if (map == null || bike == null || !mounted) return;
    final FollowCameraFrame? frame = _follow.frame(
      bike: bike,
      heading: _motion.heading,
      moving: _motion.animating ||
          _motion.speedMps >= MapAnimationConfig.stationarySpeedMps,
      now: DateTime.now(),
      visibleHeightPx: _visibleHeight,
      force: force,
    );
    if (frame == null) return;
    AppLogger.i(
      'Camera',
      'animateCamera source=follow type=newCameraPosition '
      'zoom=${frame.zoom.toStringAsFixed(2)} '
      'bearing=${frame.bearing.toStringAsFixed(1)} '
      'target=${_fmt(frame.target)} bike=${_fmt(bike)} tilt=0',
    );
    _programmatic = true;
    await map.animateCamera(
      gmaps.CameraUpdate.newCameraPosition(
        gmaps.CameraPosition(
          target: _g(frame.target),
          zoom: frame.zoom,
          tilt: MapAnimationConfig.cameraTilt,
          bearing: frame.bearing,
        ),
      ),
    );
  }

  Future<void> _logScreenPoint(
    gmaps.GoogleMapController map,
    String label,
    LatLng? point,
  ) async {
    if (point == null || !mounted) return;
    final Size view = context.size ?? Size.zero;
    try {
      final gmaps.ScreenCoordinate screen =
          await map.getScreenCoordinate(_g(point));
      AppLogger.i(
        'Camera',
        '$label screenX=${screen.x} screenY=${screen.y} '
        'view=${view.width.toStringAsFixed(0)}x${view.height.toStringAsFixed(0)}',
      );
    } catch (error) {
      AppLogger.i('Camera', '$label screen lookup failed $error');
    }
  }

  String _fmt(LatLng? point) {
    if (point == null) return 'none';
    return '${point.latitude.toStringAsFixed(5)},${point.longitude.toStringAsFixed(5)}';
  }

  String _distanceLabel(OrderTrackingState state) {
    final double meters = _motion.remainingMeters;
    if (meters > 1) {
      if (meters < 1000) return '${meters.round()} m';
      return '${(meters / 1000).toStringAsFixed(2)} km';
    }
    return state.route?.distanceLabel ?? '—';
  }

  EdgeInsets _mapPadding(MediaQueryData media) {
    if (_overlayPadding != EdgeInsets.zero) return _overlayPadding;
    final double sheet = (_sheet.isAttached ? _sheet.size : _extent) * media.size.height;
    return EdgeInsets.fromLTRB(16, media.padding.top + 64, 16, sheet);
  }

  void _syncOverlayPadding() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final MediaQueryData media = MediaQuery.of(context);
      final double sheet = (_sheet.isAttached ? _sheet.size : _extent) * media.size.height;
      final double top = media.padding.top + 64;
      final EdgeInsets next = EdgeInsets.fromLTRB(16, top, 16, sheet);
      if ((next.top - _overlayPadding.top).abs() < 4 &&
          (next.bottom - _overlayPadding.bottom).abs() < 4 &&
          (next.right - _overlayPadding.right).abs() < 4 &&
          _overlayPadding != EdgeInsets.zero) {
        return;
      }
      setState(() => _overlayPadding = next);
    });
  }

  gmaps.LatLng _g(LatLng point) => gmaps.LatLng(point.latitude, point.longitude);

  Set<gmaps.Marker> _markers(OrderTrackingState state) {
    final Set<gmaps.Marker> markers = {};
    final bool started = _rideStarted(state.status);
    final TrackingPlace? pickup = state.source;
    if (!started && pickup != null && _motion.position == null) {
      markers.add(
        gmaps.Marker(
          markerId: const gmaps.MarkerId('pickup'),
          position: _g(pickup.coordinates),
          icon: _pickupIcon,
          anchor: const Offset(0.5, 0.5),
          infoWindow: gmaps.InfoWindow(title: 'Pickup', snippet: pickup.label),
        ),
      );
    }
    final TrackingPlace? drop = state.destination;
    if (started && drop != null) {
      markers.add(
        gmaps.Marker(
          markerId: const gmaps.MarkerId('drop'),
          position: _g(drop.coordinates),
          icon: _dropIcon,
          anchor: const Offset(0.5, 0.92),
          infoWindow: gmaps.InfoWindow(title: 'Drop', snippet: drop.label),
        ),
      );
    }
    final LatLng? partner = _motion.position;
    if (partner != null && _partnerIconReady) {
      markers.add(
        gmaps.Marker(
          markerId: const gmaps.MarkerId('partner'),
          position: _g(partner),
          icon: _partnerIcon,
          rotation: _motion.heading,
          flat: true,
          anchor: const Offset(0.5, 0.5),
          zIndexInt: 4,
          infoWindow: gmaps.InfoWindow(
            title: state.deliveryPartnerId ?? 'Partner',
            snippet: state.speedLabel,
          ),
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

  Set<gmaps.Polyline> _polylines(OrderTrackingState state) {
    final List<LatLng> points = _motion.remaining.length >= 2
        ? _motion.remaining
        : (state.route?.points ?? const <LatLng>[]);
    if (points.length < 2) return {};
    final List<gmaps.LatLng> google = points.map(_g).toList();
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
        color: const Color(0xFF2563EB),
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
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocConsumer<OrderTrackingBloc, OrderTrackingState>(
        listenWhen: (previous, current) =>
            previous.partner != current.partner ||
            previous.source != current.source ||
            previous.destination != current.destination ||
            previous.route != current.route ||
            previous.status != current.status,
        listener: (context, state) {
          if (state.route != null) {
            final bool changed = _motion.setRoute(state.route!.points);
            if (changed || _fitWhenReady != null) {
              _scheduleRouteFit('route-ready');
            }
          }
          if (state.status != _seenStatus) {
            final bool hadStatus = _seenStatus != null;
            _seenStatus = state.status;
            if (hadStatus) _scheduleRouteFit('stage');
          }
          final PartnerLocation? partner = state.partner;
          if (partner != null) {
            _placePartner(state, partner);
          } else if (!_fittedOnce &&
              (state.source != null || (state.route?.points.length ?? 0) >= 2)) {
            _fittedOnce = true;
            _scheduleRouteFit('route-ready');
          }
        },
        builder: (context, state) {
          final LatLng camera = _motion.position ??
              state.source?.coordinates ??
              state.destination?.coordinates ??
              _fallback;
          final MediaQueryData media = MediaQuery.of(context);
          final EdgeInsets padding = _mapPadding(media);
          _visibleHeight = (media.size.height - padding.top - padding.bottom)
              .clamp(160, media.size.height);
          _syncOverlayPadding();
          return Stack(
            children: [
              gmaps.GoogleMap(
                initialCameraPosition: gmaps.CameraPosition(
                  target: _g(camera),
                  zoom: 12,
                  tilt: 0,
                  bearing: 0,
                ),
                padding: padding,
                markers: _markers(state),
                polylines: _polylines(state),
                myLocationButtonEnabled: false,
                zoomControlsEnabled: false,
                mapToolbarEnabled: false,
                compassEnabled: false,
                onMapCreated: (controller) {
                  _map = controller;
                  if (!_mapReady.isCompleted) _mapReady.complete(controller);
                  _fittedOnce = true;
                  _scheduleRouteFit('map-open', force: true);
                },
                onCameraMoveStarted: () {
                  if (_programmatic) return;
                  if (_following) setState(() => _following = false);
                },
                onCameraIdle: () => _programmatic = false,
              ),
              SafeArea(
                key: _headerKey,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: _CircleButton(
                      icon: Icons.arrow_back_rounded,
                      onPressed: () => context.pop(),
                    ),
                  ),
                ),
              ),
              if (state.errorMessage != null)
                Positioned(
                  top: MediaQuery.paddingOf(context).top + 64,
                  left: 16,
                  right: 16,
                  child: Material(
                    color: AppColors.error,
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      child: Text(
                        state.errorMessage!,
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                  ),
                ),
              Positioned(
                key: _etaKey,
                left: 16,
                top: media.padding.top + 68,
                child: _LiveEta(
                  minutes: state.route?.etaLabel,
                  distance: _distanceLabel(state),
                ),
              ),
              Positioned(
                key: _recenterKey,
                right: 16,
                bottom: padding.bottom + 16,
                child: _CircleButton(
                  icon: Icons.my_location_rounded,
                  onPressed: () {
                    setState(() => _following = true);
                    if (_follow.recenterResumesFollow()) {
                      _scheduleFollow(force: true);
                    } else {
                      _scheduleRouteFit('recenter', force: true);
                    }
                  },
                ),
              ),
              DraggableScrollableSheet(
                controller: _sheet,
                initialChildSize: 0.28,
                minChildSize: 0.22,
                maxChildSize: 0.55,
                snap: true,
                snapSizes: const [0.22, 0.28, 0.55],
                builder: (context, scrollController) {
                  return _TrackingCard(
                    key: _sheetKey,
                    state: state,
                    distanceLabel: _distanceLabel(state),
                    expanded: _extent > 0.40,
                    scrollController: scrollController,
                    onRefresh: state.refreshingRoute
                        ? null
                        : () => context
                            .read<OrderTrackingBloc>()
                            .add(const TrackingRefreshRequested()),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CircleButton extends StatelessWidget {
  const _CircleButton({required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: const CircleBorder(),
      elevation: 3,
      child: IconButton(onPressed: onPressed, icon: Icon(icon)),
    );
  }
}

class _LiveEta extends StatelessWidget {
  const _LiveEta({required this.minutes, required this.distance});

  final String? minutes;
  final String distance;

  @override
  Widget build(BuildContext context) {
    if ((minutes == null || minutes == '—') && distance == '—') {
      return const SizedBox.shrink();
    }
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: isDark ? AppColors.darkSurface : Colors.white,
      elevation: 3,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              minutes ?? '—',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
            ),
            Text(
              '$distance away',
              style: const TextStyle(color: AppColors.secondaryText, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrackingCard extends StatelessWidget {
  const _TrackingCard({
    super.key,
    required this.state,
    required this.distanceLabel,
    required this.onRefresh,
    required this.scrollController,
    required this.expanded,
  });

  final OrderTrackingState state;
  final String distanceLabel;
  final VoidCallback? onRefresh;
  final ScrollController scrollController;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final Color pillColor = switch (state.link) {
      TrackingLinkStatus.live => AppColors.success,
      TrackingLinkStatus.offline => AppColors.secondaryText,
      TrackingLinkStatus.error => AppColors.error,
      TrackingLinkStatus.connecting => AppColors.secondary,
    };
    final String trip =
        '${state.source?.label ?? 'Pickup'} → ${state.destination?.label ?? 'Drop'}';
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: isDark ? AppColors.darkSurface : Colors.white,
      elevation: 8,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      clipBehavior: Clip.antiAlias,
      child: ListView(
        controller: scrollController,
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
        children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: pillColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    state.pillLabel,
                    style: TextStyle(
                      color: pillColor,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  state.deliveryPartnerId ?? 'Partner',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
            if (expanded) ...[
              const SizedBox(height: 12),
              Text(
                trip,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  _Stat(
                    label: 'Distance',
                    value: distanceLabel,
                  ),
                  _Stat(
                    label: 'ETA',
                    value: state.route?.etaLabel ?? '—',
                  ),
                  _Stat(label: 'Speed', value: state.speedLabel),
                ],
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: onRefresh,
                child: Text(
                  state.refreshingRoute ? 'Refreshing route…' : 'Refresh route',
                ),
              ),
            ],
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: AppColors.secondaryText, fontSize: 12),
          ),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
