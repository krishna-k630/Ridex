import 'package:material_ui/material_ui.dart';

import '../../models/lat_lng.dart';
import '../../models/map_camera.dart';
import '../../models/place_location.dart';
import 'google_map_view.dart';
import 'map_vehicle_kind.dart';

/// RideX map surface — always Google Maps for production location flows.
class RidexMapView extends StatelessWidget {
  const RidexMapView({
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
  final bool smoothDriverMotion;
  final bool trimTraveledRoute;
  final double fitPadding;
  final int followEpoch;
  final EdgeInsets mapPadding;
  final double visibleMapHeight;
  final bool rideStarted;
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
  final Color? routeColor;

  @override
  Widget build(BuildContext context) {
    return GoogleMapView(
      camera: camera,
      onCameraChanged: onCameraChanged,
      pickup: pickup,
      destination: destination,
      stops: stops,
      route: route,
      pinPosition: pinPosition,
      driverPosition: driverPosition,
      driverHeadingDegrees: driverHeadingDegrees,
      driverSpeedMps: driverSpeedMps,
      driverAccuracyMeters: driverAccuracyMeters,
      vehicleKind: vehicleKind,
      smoothDriverMotion: smoothDriverMotion,
      trimTraveledRoute: trimTraveledRoute,
      fitPadding: fitPadding,
      followEpoch: followEpoch,
      mapPadding: mapPadding,
      visibleMapHeight: visibleMapHeight,
      rideStarted: rideStarted,
      cameraStage: cameraStage,
      onMapTap: onMapTap,
      onRecenter: onRecenter,
      onCameraIdle: onCameraIdle,
      interactive: interactive,
      showRecenterButton: showRecenterButton,
      myLocationEnabled: myLocationEnabled,
      centerPinMode: centerPinMode,
      fitRoute: fitRoute,
      followDriver: followDriver,
      routeColor: routeColor,
    );
  }
}
