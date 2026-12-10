part of 'ride_bloc.dart';

class RideState extends Equatable {
  const RideState({
    this.ride,
    this.status = RideLifecycleStatus.idle,
    this.driverPose,
    this.approachRoute = const [],
    this.tripRoute = const [],
    this.camera = const MapCamera(center: LatLng(20.5937, 78.9629), zoom: 5),
    this.followCaptain = true,
    this.isDemoTracking = true,
    this.usesBackendRoute = false,
    this.backendOrderId,
    this.routeDistanceMeters,
    this.routeDurationSeconds,
    this.connectionStatus = RealtimeConnectionStatus.disconnected,
    this.lastUpdateAt,
    this.rideStartedAt,
    this.message,
    this.rideMissing = false,
    this.debugReplay = false,
  });

  final ActiveRide? ride;
  final RideLifecycleStatus status;
  final DriverPose? driverPose;
  final List<LatLng> approachRoute;
  final List<LatLng> tripRoute;
  final MapCamera camera;
  final bool followCaptain;
  final bool isDemoTracking;

  /// True when trip polyline came from backend `/generate-route`.
  final bool usesBackendRoute;

  /// Backend order room id used for generate-route + socket join.
  final String? backendOrderId;
  final int? routeDistanceMeters;
  final int? routeDurationSeconds;
  final RealtimeConnectionStatus connectionStatus;
  final DateTime? lastUpdateAt;
  final DateTime? rideStartedAt;
  final String? message;

  /// Restore finished and there is no ride to show.
  final bool rideMissing;

  /// Debug builds only: the bike is driven by a replay along the route.
  final bool debugReplay;

  List<LatLng> get activePolyline {
    // Trip leg: pickup → destination. Approach leg: captain → pickup.
    if (status == RideLifecycleStatus.rideInProgress ||
        status == RideLifecycleStatus.rideStarted ||
        status == RideLifecycleStatus.destinationApproaching ||
        status == RideLifecycleStatus.destinationReached) {
      return tripRoute;
    }
    if (approachRoute.length >= 2) return approachRoute;
    // A backend order route runs pickup → destination. Drawing it while the
    // captain is still coming to the pickup puts the bike on the wrong leg,
    // so the approach shows no line until a captain → pickup route exists.
    if (usesBackendRoute) return const <LatLng>[];
    return tripRoute;
  }

  /// While the captain is coming to the pickup on a backend order, the
  /// order's pickup → destination route is shown as context (not tracked),
  /// so the customer always sees their trip.
  List<LatLng> get previewPolyline {
    if (!usesBackendRoute || tripRoute.length < 2) return const <LatLng>[];
    if (identical(activePolyline, tripRoute)) return const <LatLng>[];
    return tripRoute;
  }

  String? get rideDurationLabel {
    final DateTime? started = rideStartedAt;
    if (started == null) return null;
    final int seconds = DateTime.now().difference(started).inSeconds;
    final int m = seconds ~/ 60;
    final int s = seconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  String? get routeDistanceLabel {
    final int? meters = routeDistanceMeters;
    if (meters == null || meters <= 0) return null;
    if (meters < 1000) return '$meters m';
    return '${(meters / 1000).toStringAsFixed(1)} km';
  }

  String? get routeDurationLabel {
    final int? seconds = routeDurationSeconds;
    if (seconds == null || seconds <= 0) return null;
    final int minutes = (seconds / 60).round().clamp(1, 9999);
    if (minutes < 60) return '$minutes min';
    final int hours = minutes ~/ 60;
    final int rem = minutes % 60;
    return rem == 0 ? '${hours}h' : '${hours}h ${rem}m';
  }

  RideState copyWith({
    ActiveRide? ride,
    RideLifecycleStatus? status,
    DriverPose? driverPose,
    List<LatLng>? approachRoute,
    List<LatLng>? tripRoute,
    MapCamera? camera,
    bool? followCaptain,
    bool? isDemoTracking,
    bool? usesBackendRoute,
    String? backendOrderId,
    int? routeDistanceMeters,
    int? routeDurationSeconds,
    RealtimeConnectionStatus? connectionStatus,
    DateTime? lastUpdateAt,
    DateTime? rideStartedAt,
    String? message,
    bool? rideMissing,
    bool? debugReplay,
    bool clearRide = false,
    bool clearPose = false,
    bool clearMessage = false,
    bool clearBackendOrderId = false,
    bool clearRouteMetrics = false,
  }) {
    return RideState(
      ride: clearRide ? null : (ride ?? this.ride),
      status: status ?? this.status,
      driverPose: clearPose ? null : (driverPose ?? this.driverPose),
      approachRoute: approachRoute ?? this.approachRoute,
      tripRoute: tripRoute ?? this.tripRoute,
      camera: camera ?? this.camera,
      followCaptain: followCaptain ?? this.followCaptain,
      isDemoTracking: isDemoTracking ?? this.isDemoTracking,
      usesBackendRoute: usesBackendRoute ?? this.usesBackendRoute,
      backendOrderId: clearBackendOrderId
          ? null
          : (backendOrderId ?? this.backendOrderId),
      routeDistanceMeters: clearRouteMetrics
          ? null
          : (routeDistanceMeters ?? this.routeDistanceMeters),
      routeDurationSeconds: clearRouteMetrics
          ? null
          : (routeDurationSeconds ?? this.routeDurationSeconds),
      connectionStatus: connectionStatus ?? this.connectionStatus,
      lastUpdateAt: lastUpdateAt ?? this.lastUpdateAt,
      rideStartedAt: rideStartedAt ?? this.rideStartedAt,
      message: clearMessage ? null : (message ?? this.message),
      rideMissing: rideMissing ?? this.rideMissing,
      debugReplay: debugReplay ?? this.debugReplay,
    );
  }

  @override
  List<Object?> get props => [
        ride,
        status,
        driverPose,
        approachRoute,
        tripRoute,
        camera,
        followCaptain,
        isDemoTracking,
        usesBackendRoute,
        backendOrderId,
        routeDistanceMeters,
        routeDurationSeconds,
        connectionStatus,
        lastUpdateAt,
        rideStartedAt,
        message,
        rideMissing,
        debugReplay,
      ];
}
