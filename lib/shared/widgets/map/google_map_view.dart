import 'dart:async';

import 'package:google_maps_flutter/google_maps_flutter.dart' as gmaps;
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_shadows.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/app_logger.dart';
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
    this.vehicleKind = MapVehicleKind.bike,
    this.fitPadding = 72,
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
  final MapVehicleKind vehicleKind;

  final double fitPadding;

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

/// Static and booking maps (home, search, booking, picker). Live ride
/// tracking uses [LiveTrackingMap] instead.
class _GoogleMapViewState extends State<GoogleMapView> {
  gmaps.GoogleMapController? _controller;
  bool _updatingFromParent = false;
  bool _gestureActive = false;
  bool _mapReady = false;
  bool _mapTimedOut = false;
  List<LatLng> _lastFittedRoute = const [];
  bool _cameraProgrammatic = false;
  MapVehicleKind _loadedKind = MapVehicleKind.bike;
  gmaps.BitmapDescriptor _captainIcon = MapMarkerIcons.bikeOrFallback;
  gmaps.BitmapDescriptor _pickupIcon = gmaps
      .BitmapDescriptor.defaultMarkerWithHue(gmaps.BitmapDescriptor.hueAzure);
  gmaps.BitmapDescriptor _dropIcon = gmaps
      .BitmapDescriptor.defaultMarkerWithHue(gmaps.BitmapDescriptor.hueRed);

  @override
  void initState() {
    super.initState();
    _loadMarkerIcons();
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

    if (widget.pickup != null) {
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

    {
      for (var i = 0; i < widget.stops.length; i++) {
        final PlaceLocation stop = widget.stops[i];
        markers.add(
          gmaps.Marker(
            markerId: gmaps.MarkerId('stop_$i'),
            position: _toGoogle(stop.coordinates),
            icon: _pickupIcon,
            anchor: const Offset(0.5, 0.5),
            zIndexInt: 3,
            infoWindow: gmaps.InfoWindow(
              title: 'Stop ${i + 1}',
              snippet: stop.name,
            ),
          ),
        );
      }
    }

    if (widget.destination != null) {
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

    if (widget.pinPosition != null) {
      markers.add(
        gmaps.Marker(
          markerId: const gmaps.MarkerId('pin'),
          position: _toGoogle(widget.pinPosition!),
          infoWindow: const gmaps.InfoWindow(title: 'Selected location'),
        ),
      );
    }

    final LatLng? driver = widget.driverPosition;
    if (driver != null) {
      markers.add(
        gmaps.Marker(
          markerId: const gmaps.MarkerId('captain_bike'),
          position: _toGoogle(driver),
          rotation: widget.driverHeadingDegrees ?? 0,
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
    final List<LatLng> points = widget.route;
    if (points.length < 2) return {};
    final List<gmaps.LatLng> google = points.map(_toGoogle).toList();
    final Color color = widget.routeColor ?? AppColors.primary;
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

  @override
  void didUpdateWidget(covariant GoogleMapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.vehicleKind != _loadedKind) {
      _loadMarkerIcons();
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
            if (widget.fitRoute && widget.route.length >= 2) {
              await _fitRoute(widget.route);
              AppLogger.i(
                'Maps',
                'fitRoute applied points=${widget.route.length}',
              );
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
                onTap: () => widget.onRecenter?.call(),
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
    _controller = null;
    super.dispose();
  }
}
