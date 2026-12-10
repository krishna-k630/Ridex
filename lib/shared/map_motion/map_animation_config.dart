import '../widgets/map/map_vehicle_kind.dart';

/// Shared live-tracking motion settings. Widgets read these instead of
/// hardcoding durations, zoom, or route width.
abstract final class MapAnimationConfig {
  static const int socketIntervalMs = 4000;
  static const int bikeMoveMs = 3800;
  static const int rotationMs = 500;
  static const int cameraTransitionMs = 800;

  static const double defaultTrackingZoom = 15.5;
  static const double minTrackingZoom = 14.5;
  static const double maxTrackingZoom = 17;

  /// Flat map. Overview is north-up; follow mode turns the camera with the captain.
  static const double cameraTilt = 0;
  static const double routeFramePadding = 24;

  /// Share of the visible map height between the bike and the camera target,
  /// so the bike sits below center and the upcoming road stays in view.
  static const double followBelowCenter = 0.22;

  /// Largest bearing change in one camera step. Stops a 180° or 360° snap.
  static const double maxCameraBearingStep = 32;

  static const int routeWidth = 7;
  static const int routeOutlineWidth = 11;

  static const double lookAheadMeters = 42;
  static const double boundsPadding = 148;

  /// Movement smaller than this, after accuracy, is treated as parked.
  static const double stationaryMeters = 4;
  static const double stationarySpeedMps = 0.6;

  /// GPS farther than this from the last rendered point snaps instead of gliding.
  static const double snapJumpMeters = 280;

  /// Sideways distance that means the captain left the drawn road.
  static const double deviationMeters = 70;

  static const double minRotationDegrees = 8;
  static const double approachRemainingMeters = 160;
  static const double fastSpeedMps = 11;

  static const MapVehicleKind defaultVehicle = MapVehicleKind.bike;
}
