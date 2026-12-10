import 'dart:async';
import 'dart:developer' as developer;

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/env_config.dart';
import '../../../../core/utils/app_logger.dart';
import '../../../../features/ride_booking/domain/entities/route_info.dart';
import '../../../../services/location/generate_route_service.dart';
import '../../../../services/realtime/mock_realtime_service.dart';
import '../../../../services/realtime/realtime_events.dart';
import '../../../../services/realtime/realtime_service.dart';
import '../../../../shared/map_motion/map_animation_config.dart';
import '../../../../shared/map_motion/route_progress_tracker.dart';
import '../../../../shared/models/lat_lng.dart';
import '../../../../shared/models/map_camera.dart';
import '../../../../shared/models/place_location.dart';
import '../../../ride_booking/domain/entities/active_ride.dart';
import '../../../ride_booking/domain/entities/assigned_driver.dart';
import '../../../ride_booking/domain/entities/cancellation_reason.dart';
import '../../../ride_booking/domain/entities/ride_lifecycle.dart';
import '../../data/services/demo_tracking_simulator.dart';
import '../../domain/entities/driver_pose.dart';
import '../../domain/repositories/active_ride_repository.dart';

part 'ride_event.dart';
part 'ride_state.dart';

/// Authoritative ride execution lifecycle (Phase 4 + backend route/socket).
class RideBloc extends Bloc<RideEvent, RideState> {
  RideBloc({
    required ActiveRideRepository activeRideRepository,
    required ActiveRideActions rideActions,
    required RealtimeService realtime,
    required MockRealtimeService mockRealtime,
    required DemoTrackingSimulator simulator,
    required GenerateRouteService generateRouteService,
    bool? preferBackendRoute,
  })  : _repo = activeRideRepository,
        _actions = rideActions,
        _realtime = realtime,
        _mockRealtime = mockRealtime,
        _simulator = simulator,
        _generateRoute = generateRouteService,
        _preferBackendRoute =
            preferBackendRoute ?? EnvConfig.hasLiveBackend,
        super(const RideState()) {
    on<RideSessionStarted>(_onStarted);
    on<RideRestoreRequested>(_onRestore);
    on<RideLocationTick>(_onLocationTick);
    on<RideRealtimeStatus>(_onRealtimeStatus);
    on<RideConnectionChanged>(_onConnectionChanged);
    on<RideSimulateOtpVerified>(_onOtpVerified);
    on<RideCancelRequested>(_onCancel);
    on<RideCameraMoved>(_onCameraMoved);
    on<RideFollowToggled>(_onFollowToggled);
    on<RideRecenterRequested>(_onRecenter);
    on<RideLocatePartnerRequested>(_onLocatePartner);
    on<RideClearSession>(_onClear);
  }

  final ActiveRideRepository _repo;
  final ActiveRideActions _actions;
  final RealtimeService _realtime;
  final MockRealtimeService _mockRealtime;
  final DemoTrackingSimulator _simulator;
  final GenerateRouteService _generateRoute;
  final bool _preferBackendRoute;

  StreamSubscription<DriverLocationUpdate>? _locationSub;
  StreamSubscription<RideRealtimeEvent>? _eventSub;
  StreamSubscription<RealtimeConnectionStatus>? _statusSub;
  final Set<String> _seenEventIds = {};
  int _lastSequence = -1;
  DateTime? _rideStartedAt;
  bool _usingLiveSocket = false;
  final RouteProgressTracker _routeProgress = RouteProgressTracker();
  List<LatLng>? _progressPath;
  bool _receivedLiveGps = false;
  String? _activeOrderId;

  RealtimeService get _activeRealtime =>
      _usingLiveSocket ? _realtime : _mockRealtime;

  Future<void> _onStarted(
    RideSessionStarted event,
    Emitter<RideState> emit,
  ) async {
    await _detachStreams();
    _seenEventIds.clear();
    _lastSequence = -1;
    _rideStartedAt = null;
    _usingLiveSocket = false;
    _receivedLiveGps = false;
    _activeOrderId = null;

    final ActiveRide ride = event.ride.copyWith(
      status: RideLifecycleStatus.captainApproaching,
    );
    await _repo.persist(ride);

    // Integration mapping: demo ride id → shared ngrok backend order id.
    final String orderId = _preferBackendRoute
        ? EnvConfig.backendOrderId
        : ride.id;
    _activeOrderId = orderId;

    List<LatLng> tripPoints = ride.routePoints;
    bool usesBackendRoute = false;
    int? routeDistanceMeters = ride.fare.distanceMeters;
    int? routeDurationSeconds = ride.fare.durationSeconds;

    String? routeError;
    if (_preferBackendRoute) {
      try {
        final RouteInfo backendRoute =
            await _generateRoute.fetchRouteOnce(orderId: orderId);
        tripPoints = backendRoute.polylinePoints;
        usesBackendRoute = true;
        routeDistanceMeters = backendRoute.distanceMeters;
        routeDurationSeconds = backendRoute.durationSeconds;
      } catch (error, stack) {
        // Keep pre-booking / demo polyline if generate-route fails.
        usesBackendRoute = false;
        routeError = 'Backend route unavailable: $error';
        developer.log(
          'generate-route failed',
          name: 'RideBloc',
          error: error,
          stackTrace: stack,
        );
      }
    }

    final LatLng driverStart =
        ride.driver?.coordinates ?? ride.pickup.coordinates;
    final List<LatLng> approach = usesBackendRoute && tripPoints.length >= 2
        ? tripPoints
        : _repo.approachPath(
            driverStart: driverStart,
            pickup: ride.pickup.coordinates,
            tripRoute: tripPoints,
          );

    String? socketError;
    final bool liveRequired = EnvConfig.hasLiveSocket &&
        !identical(_realtime, _mockRealtime);
    _usingLiveSocket = liveRequired;
    if (liveRequired) {
      _simulator.stop();
      try {
        await _realtime.connect(authToken: EnvConfig.backendCustomerId);
        await _realtime.joinRideRoom(orderId);
      } catch (error, stack) {
        socketError = 'Live socket unavailable. Partner GPS will appear when it reconnects.';
        developer.log(
          'socket connect failed',
          name: 'RideBloc',
          error: error,
          stackTrace: stack,
        );
      }
    } else {
      await _connectRealtime(
        orderId: orderId,
        onError: (error) => socketError = error,
      );
    }

    final ActiveRide sessionRide = ride.copyWith(routePoints: tripPoints);
    await _repo.persist(sessionRide);

    // Stay on the captain. The route polyline must not pull the camera out.
    const bool followCaptain = true;
    final LatLng cameraCenter = driverStart;

    final String? capturedRouteError = routeError;
    final String? capturedSocketError = socketError;
    final String? startupMessage = () {
      final List<String> notes = <String>[
        if (capturedRouteError != null) capturedRouteError,
        if (capturedSocketError != null) capturedSocketError,
      ];
      return notes.isEmpty ? null : notes.join(' ');
    }();

    emit(
      state.copyWith(
        ride: sessionRide,
        status: RideLifecycleStatus.captainApproaching,
        approachRoute: approach,
        tripRoute: tripPoints,
        camera: MapCamera(
          center: cameraCenter,
          zoom: MapAnimationConfig.defaultTrackingZoom,
        ),
        followCaptain: followCaptain,
        isDemoTracking: !liveRequired,
        usesBackendRoute: usesBackendRoute,
        backendOrderId: orderId,
        routeDistanceMeters: routeDistanceMeters,
        routeDurationSeconds: routeDurationSeconds,
        connectionStatus: liveRequired
            ? (_realtime.isConnected
                ? RealtimeConnectionStatus.connected
                : RealtimeConnectionStatus.connecting)
            : RealtimeConnectionStatus.demoMode,
        message: startupMessage,
        rideMissing: false,
        clearMessage: startupMessage == null,
        clearPose: true,
      ),
    );

    _attachStreams();
    if (!liveRequired) {
      _simulator.startApproaching(rideId: ride.id, pathToPickup: approach);
    }
  }

  Future<bool> _connectRealtime({
    required String orderId,
    void Function(String message)? onError,
  }) async {
    final bool canUseLive =
        identical(_realtime, _mockRealtime) == false && EnvConfig.hasLiveSocket;

    if (canUseLive) {
      try {
        await _realtime.connect(authToken: EnvConfig.backendCustomerId);
        await _realtime.joinRideRoom(orderId);
        return true;
      } catch (error, stack) {
        onError?.call('Live socket unavailable.');
        developer.log(
          'socket connect failed',
          name: 'RideBloc',
          error: error,
          stackTrace: stack,
        );
      }
    }

    await _mockRealtime.connect(authToken: 'demo');
    await _mockRealtime.joinRideRoom(orderId);
    return false;
  }

  Future<void> _onRestore(
    RideRestoreRequested event,
    Emitter<RideState> emit,
  ) async {
    final ActiveRide? ride = await _repo.restore();
    if (ride == null || ride.status.isTerminal) {
      await _repo.clear();
      emit(const RideState(rideMissing: true));
      return;
    }
    add(RideSessionStarted(ride));
  }

  void _onGpsUpdate(DriverLocationUpdate update) {
    AppLogger.i(
      'Ride',
      'GPS stream tick rideId=${update.rideId} '
      'lat=${update.coordinates.latitude} lng=${update.coordinates.longitude} '
      'seq=${update.sequence} lastSeq=$_lastSequence',
    );
    // Backend often repeats sequence=0; only drop when seq is positive and stale.
    if (update.sequence > 0 && update.sequence <= _lastSequence) {
      AppLogger.i('Ride', 'GPS dropped — stale sequence ${update.sequence}');
      return;
    }
    if (update.sequence > 0) {
      _lastSequence = update.sequence;
    }
    if (_usingLiveSocket) {
      _receivedLiveGps = true;
      _simulator.stop();
    }
    add(RideLocationTick(update));
  }

  void _attachStreams() {
    _locationSub?.cancel();
    _eventSub?.cancel();
    _statusSub?.cancel();
    final RealtimeService bus = _activeRealtime;
    AppLogger.i(
      'Ride',
      'attachStreams bus=${bus.runtimeType} live=$_usingLiveSocket '
      'orderId=$_activeOrderId',
    );
    _locationSub = bus.driverLocations.listen(_onGpsUpdate);
    _eventSub = bus.rideEvents.listen((event) {
      if (_seenEventIds.contains(event.eventId)) return;
      _seenEventIds.add(event.eventId);
      add(RideRealtimeStatus(event));
    });
    _statusSub = bus.connectionStatus.listen((status) {
      add(RideConnectionChanged(status));
    });
  }

  Future<void> _detachStreams() async {
    await _locationSub?.cancel();
    await _eventSub?.cancel();
    await _statusSub?.cancel();
    _locationSub = null;
    _eventSub = null;
    _statusSub = null;
    _simulator.stop();
  }

  bool _matchesRide(String remoteId) {
    final ActiveRide? ride = state.ride;
    if (ride == null) return false;
    // Empty rideId → treat as current joined order (many backends omit it).
    if (remoteId.trim().isEmpty) {
      return _activeOrderId != null || state.backendOrderId != null;
    }
    if (ride.id == remoteId) return true;
    if (_activeOrderId != null && _activeOrderId == remoteId) return true;
    if (state.backendOrderId != null && state.backendOrderId == remoteId) {
      return true;
    }
    if (EnvConfig.backendOrderId == remoteId) return true;
    return false;
  }

  void _onConnectionChanged(
    RideConnectionChanged event,
    Emitter<RideState> emit,
  ) {
    final RealtimeConnectionStatus status = event.status;
    RideLifecycleStatus lifecycle = state.status;
    if (status == RealtimeConnectionStatus.reconnecting) {
      lifecycle = RideLifecycleStatus.reconnecting;
    } else if (status == RealtimeConnectionStatus.disconnected &&
        state.status.isActiveTracking) {
      lifecycle = RideLifecycleStatus.connectionLost;
    } else if ((status == RealtimeConnectionStatus.connected ||
            status == RealtimeConnectionStatus.demoMode) &&
        (state.status == RideLifecycleStatus.connectionLost ||
            state.status == RideLifecycleStatus.reconnecting)) {
      lifecycle = state.ride?.status ?? RideLifecycleStatus.captainApproaching;
    }
    emit(state.copyWith(connectionStatus: status, status: lifecycle));
  }

  Future<void> _onLocationTick(
    RideLocationTick event,
    Emitter<RideState> emit,
  ) async {
    final DriverLocationUpdate update = event.update;
    if (!_matchesRide(update.rideId)) {
      AppLogger.i(
        'Ride',
        'GPS IGNORED — rideId mismatch remote=${update.rideId} '
        'local=${state.ride?.id} order=$_activeOrderId backend=${state.backendOrderId}',
      );
      return;
    }
    if (state.status.isTerminal ||
        state.status == RideLifecycleStatus.idle ||
        state.status == RideLifecycleStatus.rideCancelled) {
      AppLogger.i('Ride', 'GPS IGNORED — terminal status=${state.status}');
      return;
    }

    // Captain marker only — never refresh / replace backend polyline on GPS ticks.
    final List<LatLng> path = state.activePolyline;
    if (!identical(path, _progressPath)) {
      _progressPath = path;
      _routeProgress.reset();
    }
    final int? remaining = path.length < 2
        ? null
        : _routeProgress.project(update.coordinates, path).remainingMeters.round();

    final DriverPose pose = DriverPose(
      coordinates: update.coordinates,
      headingDegrees: update.headingDegrees,
      updatedAt: update.timestamp,
      sequence: update.sequence,
      speedMps: update.speedMps,
      accuracyMeters: update.accuracyMeters,
      remainingMeters: remaining,
      // Backend duration only. Do not invent a traffic ETA from local speed.
      etaSeconds: state.routeDurationSeconds,
    );

    AppLogger.i(
      'Ride',
      'BIKE MOVE lat=${pose.coordinates.latitude} '
      'lng=${pose.coordinates.longitude} heading=${pose.headingDegrees} '
      'speed=${pose.speedMps} remaining=${remaining}m',
    );

    emit(
      state.copyWith(
        driverPose: pose,
        followCaptain: state.driverPose == null || state.followCaptain,
        isDemoTracking: !_usingLiveSocket,
        camera: MapCamera(
          center: pose.coordinates,
          zoom: state.camera.zoom,
        ),
        lastUpdateAt: update.timestamp,
        message: _receivedLiveGps
            ? 'Live partner GPS'
            : state.message,
      ),
    );

    final ActiveRide? ride = state.ride;
    final AssignedDriver? driver = ride?.driver;
    if (ride != null &&
        driver != null &&
        !state.status.isTerminal &&
        state.status != RideLifecycleStatus.rideCancelled) {
      final ActiveRide snapshot = ride.copyWith(
        driver: driver.copyWith(coordinates: pose.coordinates),
        status: state.status,
      );
      await _repo.persist(snapshot);
      if (state.status.isTerminal || state.ride == null) {
        await _repo.clear();
      }
    }
  }

  Future<void> _onRealtimeStatus(
    RideRealtimeStatus event,
    Emitter<RideState> emit,
  ) async {
    final RideRealtimeEvent rt = event.event;
    final ActiveRide? ride = state.ride;
    if (ride == null || !_matchesRide(rt.rideId)) return;
    if (state.status.isTerminal) return;

    switch (rt.name) {
      case RealtimeEventNames.rideArriving:
        emit(state.copyWith(status: RideLifecycleStatus.captainApproaching));
        await _repo.persist(
          ride.copyWith(status: RideLifecycleStatus.captainApproaching),
        );
      case RealtimeEventNames.rideArrived:
        _simulator.stop();
        emit(
          state.copyWith(
            status: RideLifecycleStatus.awaitingOtp,
            message: 'Your captain has arrived. Share the ride OTP.',
          ),
        );
        await _repo.persist(
          ride.copyWith(status: RideLifecycleStatus.awaitingOtp),
        );
      case RealtimeEventNames.rideStarted:
        _rideStartedAt ??= DateTime.now();
        emit(
          state.copyWith(
            status: RideLifecycleStatus.rideInProgress,
            rideStartedAt: _rideStartedAt,
            clearMessage: true,
          ),
        );
        await _repo.persist(
          ride.copyWith(status: RideLifecycleStatus.rideInProgress),
        );
      case RealtimeEventNames.rideStatusUpdate:
        if (rt.payload['phase'] == 'destination_approaching') {
          emit(
            state.copyWith(status: RideLifecycleStatus.destinationApproaching),
          );
          await _repo.persist(
            ride.copyWith(status: RideLifecycleStatus.destinationApproaching),
          );
        }
      case RealtimeEventNames.rideCompleted:
        _simulator.stop();
        emit(
          state.copyWith(
            status: RideLifecycleStatus.rideCompleted,
            message: 'Ride completed',
          ),
        );
        await _repo.persist(
          ride.copyWith(status: RideLifecycleStatus.rideCompleted),
        );
        await _repo.clear();
      case RealtimeEventNames.rideCancelled:
        _simulator.stop();
        emit(state.copyWith(status: RideLifecycleStatus.rideCancelled));
        await _repo.clear();
    }
  }

  Future<void> _onOtpVerified(
    RideSimulateOtpVerified event,
    Emitter<RideState> emit,
  ) async {
    final ActiveRide? ride = state.ride;
    if (ride == null) return;
    if (state.status != RideLifecycleStatus.awaitingOtp &&
        state.status != RideLifecycleStatus.captainArrived) {
      return;
    }

    await _actions.confirmOtpVerified(rideId: ride.id);
    emit(state.copyWith(status: RideLifecycleStatus.otpVerified));
    _rideStartedAt = DateTime.now();
    emit(
      state.copyWith(
        status: RideLifecycleStatus.rideInProgress,
        rideStartedAt: _rideStartedAt,
        message: state.isDemoTracking
            ? 'Demo: captain verified OTP. Ride started.'
            : 'Captain verified OTP. Ride started.',
      ),
    );
    await _repo.persist(
      ride.copyWith(status: RideLifecycleStatus.rideInProgress),
    );
    if (state.isDemoTracking) {
      _simulator.startTrip(
        rideId: ride.id,
        pathToDestination: state.tripRoute.isNotEmpty
            ? state.tripRoute
            : ride.routePoints,
      );
    }
  }

  Future<void> _onCancel(
    RideCancelRequested event,
    Emitter<RideState> emit,
  ) async {
    final String? rideId = state.ride?.id;
    emit(
      state.copyWith(
        status: RideLifecycleStatus.rideCancelled,
        message: 'Ride cancelled',
        clearRide: true,
        clearPose: true,
        clearBackendOrderId: true,
        clearRouteMetrics: true,
      ),
    );
    _simulator.stop();
    await _detachStreams();
    if (rideId != null) {
      await _actions.cancelRide(rideId: rideId, reason: event.reason);
      if (!_usingLiveSocket) {
        _mockRealtime.emitRideEvent(
          _mockRealtime.buildEvent(
            name: RealtimeEventNames.rideCancelled,
            rideId: rideId,
            payload: {'reason': event.reason.name},
          ),
        );
      }
    }
    final String? orderId = _activeOrderId;
    if (orderId != null) {
      try {
        await _activeRealtime.leaveRideRoom(orderId);
      } catch (_) {}
    }
    _activeOrderId = null;
    _usingLiveSocket = false;
    await _repo.clear();
  }

  void _onCameraMoved(RideCameraMoved event, Emitter<RideState> emit) {
    // A user pan or pinch pauses follow until Recenter. Programmatic camera
    // moves are not reported here.
    emit(state.copyWith(camera: event.camera, followCaptain: false));
  }

  void _onFollowToggled(RideFollowToggled event, Emitter<RideState> emit) {
    emit(state.copyWith(followCaptain: event.follow));
  }

  void _onRecenter(RideRecenterRequested event, Emitter<RideState> emit) {
    final DriverPose? pose = state.driverPose;
    if (pose == null) return;
    emit(
      state.copyWith(
        followCaptain: true,
        camera: MapCamera(
          center: pose.coordinates,
          zoom: MapAnimationConfig.defaultTrackingZoom,
        ),
      ),
    );
  }

  Future<void> _onLocatePartner(
    RideLocatePartnerRequested event,
    Emitter<RideState> emit,
  ) async {
    final ActiveRide? ride = state.ride;
    if (ride == null || state.status.isTerminal) return;

    final String orderId = state.backendOrderId?.trim().isNotEmpty == true
        ? state.backendOrderId!
        : (_preferBackendRoute ? EnvConfig.backendOrderId : ride.id);
    _activeOrderId = orderId;
    AppLogger.i('Ride', 'LocatePartner orderId=$orderId');

    emit(
      state.copyWith(
        backendOrderId: orderId,
        message: 'Loading route & joining partner room…',
      ),
    );

    // Always refresh backend polyline so the map shows the road route.
    List<LatLng> tripPoints = state.tripRoute;
    bool usesBackendRoute = state.usesBackendRoute;
    int? routeDistanceMeters = state.routeDistanceMeters;
    int? routeDurationSeconds = state.routeDurationSeconds;
    try {
      _generateRoute.clearCache(orderId);
      final RouteInfo backendRoute =
          await _generateRoute.fetchRouteOnce(orderId: orderId);
      tripPoints = backendRoute.polylinePoints;
      usesBackendRoute = true;
      routeDistanceMeters = backendRoute.distanceMeters;
      routeDurationSeconds = backendRoute.durationSeconds;
      AppLogger.i(
        'Ride',
        'LocatePartner route ready points=${tripPoints.length} '
        'center=${tripPoints[tripPoints.length ~/ 2].latitude},'
        '${tripPoints[tripPoints.length ~/ 2].longitude}',
      );
    } catch (error) {
      AppLogger.e('Ride', 'LocatePartner generate-route failed', error);
    }

    final bool canUseLive =
        identical(_realtime, _mockRealtime) == false && EnvConfig.hasLiveSocket;

    if (!canUseLive) {
      await _mockRealtime.connect(authToken: 'demo');
      await _mockRealtime.joinRideRoom(orderId);
      final LatLng center =
          state.driverPose?.coordinates ?? ride.pickup.coordinates;
      emit(
        state.copyWith(
          ride: ride.copyWith(routePoints: tripPoints),
          approachRoute: tripPoints.length >= 2 ? tripPoints : state.approachRoute,
          tripRoute: tripPoints,
          usesBackendRoute: usesBackendRoute,
          routeDistanceMeters: routeDistanceMeters,
          routeDurationSeconds: routeDurationSeconds,
          connectionStatus: RealtimeConnectionStatus.demoMode,
          isDemoTracking: true,
          followCaptain: true,
          camera: MapCamera(
            center: center,
            zoom: MapAnimationConfig.defaultTrackingZoom,
          ),
          message: 'Demo mode — joined local room $orderId',
        ),
      );
      return;
    }

    try {
      await _realtime.connect(authToken: EnvConfig.backendCustomerId);
      await _realtime.joinRideRoom(orderId);

      _simulator.stop();
      await _locationSub?.cancel();
      await _eventSub?.cancel();
      await _statusSub?.cancel();
      _locationSub = null;
      _eventSub = null;
      _statusSub = null;
      _usingLiveSocket = true;
      _receivedLiveGps = false;
      _lastSequence = -1;
      _attachStreams();
      AppLogger.i('Ride', 'LocatePartner streams re-attached for live GPS');

      final DriverPose? pose = state.driverPose;
      final LatLng seed = pose?.coordinates ?? ride.pickup.coordinates;
      final LatLng center = seed;

      final PlaceLocation pickup = tripPoints.isNotEmpty
          ? PlaceLocation(
              id: ride.pickup.id,
              name: ride.pickup.name,
              address: ride.pickup.address,
              coordinates: tripPoints.first,
            )
          : ride.pickup;
      final PlaceLocation drop = tripPoints.length >= 2
          ? PlaceLocation(
              id: ride.destination.id,
              name: ride.destination.name,
              address: ride.destination.address,
              coordinates: tripPoints.last,
            )
          : ride.destination;

      final AssignedDriver seededDriver = ride.driver?.copyWith(
            coordinates: seed,
          ) ??
          AssignedDriver(
            id: 'partner_live',
            name: 'Live Partner',
            rating: 4.9,
            tripsCompleted: 0,
            vehicleModel: 'Partner vehicle',
            registrationNumber: 'LIVE',
            vehicleType: ride.vehicle.type,
            etaMinutes: 4,
            phoneMasked: '98XXXX0000',
            photoInitials: 'LP',
            rideOtp: '0000',
            coordinates: seed,
          );

      final ActiveRide updatedRide = ActiveRide(
        id: ride.id,
        pickup: pickup,
        destination: drop,
        stops: ride.stops,
        routePoints: tripPoints,
        vehicle: ride.vehicle,
        fare: ride.fare,
        paymentMethod: ride.paymentMethod,
        status: ride.status,
        driver: seededDriver,
        createdAt: ride.createdAt,
      );
      await _repo.persist(updatedRide);

      emit(
        state.copyWith(
          ride: updatedRide,
          approachRoute: tripPoints.length >= 2 ? tripPoints : state.approachRoute,
          tripRoute: tripPoints,
          usesBackendRoute: usesBackendRoute,
          routeDistanceMeters: routeDistanceMeters,
          routeDurationSeconds: routeDurationSeconds,
          isDemoTracking: false,
          connectionStatus: RealtimeConnectionStatus.connected,
          followCaptain: true,
          camera: MapCamera(
            center: center,
            zoom: MapAnimationConfig.defaultTrackingZoom,
          ),
          message: 'Joined room — waiting for location:update',
        ),
      );
      AppLogger.i(
        'Ride',
        'LocatePartner done — listening for location:update on orderId=$orderId '
        'points=${tripPoints.length} camera=${center.latitude},${center.longitude}',
      );
    } catch (error, stack) {
      AppLogger.e('Ride', 'LocatePartner socket failed', error);
      developer.log(
        'locate partner failed',
        name: 'RideBloc',
        error: error,
        stackTrace: stack,
      );
      emit(
        state.copyWith(
          message: 'Could not join partner room. Check socket connection.',
        ),
      );
    }
  }

  Future<void> _onClear(RideClearSession event, Emitter<RideState> emit) async {
    await _detachStreams();
    await _repo.clear();
    _activeOrderId = null;
    _usingLiveSocket = false;
    emit(const RideState());
  }

  @override
  Future<void> close() async {
    await _detachStreams();
    return super.close();
  }
}
