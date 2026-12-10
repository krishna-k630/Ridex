import 'dart:async';

import 'package:uuid/uuid.dart';

import '../../shared/models/lat_lng.dart';
import 'realtime_events.dart';
import 'realtime_service.dart';

/// Demo realtime bus. Emits simulated events — not a live Captain App connection.
class MockRealtimeService implements RealtimeService {
  MockRealtimeService({Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final Uuid _uuid;
  final StreamController<RealtimeConnectionStatus> _statusController =
      StreamController<RealtimeConnectionStatus>.broadcast();
  final StreamController<DriverLocationUpdate> _locationController =
      StreamController<DriverLocationUpdate>.broadcast();
  final StreamController<RideRealtimeEvent> _eventController =
      StreamController<RideRealtimeEvent>.broadcast();

  String? _activeRideId;
  bool _connected = false;
  int _sequence = 0;

  @override
  Stream<RealtimeConnectionStatus> get connectionStatus =>
      _statusController.stream;

  @override
  Stream<DriverLocationUpdate> get driverLocations =>
      _locationController.stream;

  @override
  Stream<RideRealtimeEvent> get rideEvents => _eventController.stream;

  @override
  bool get isConnected => _connected;

  @override
  Future<void> connect({required String authToken}) async {
    _statusController.add(RealtimeConnectionStatus.connecting);
    await Future<void>.delayed(const Duration(milliseconds: 400));
    _connected = true;
    _statusController.add(RealtimeConnectionStatus.demoMode);
  }

  @override
  Future<void> disconnect() async {
    _connected = false;
    _activeRideId = null;
    _statusController.add(RealtimeConnectionStatus.disconnected);
  }

  @override
  Future<void> joinRideRoom(String rideId) async {
    _activeRideId = rideId;
  }

  @override
  Future<void> leaveRideRoom(String rideId) async {
    if (_activeRideId == rideId) _activeRideId = null;
  }

  void emitLocation(DriverLocationUpdate update) {
    if (!_locationController.isClosed) {
      _locationController.add(update);
    }
  }

  void emitRideEvent(RideRealtimeEvent event) {
    if (!_eventController.isClosed) {
      _eventController.add(event);
    }
  }

  DriverLocationUpdate buildLocation({
    required String rideId,
    required LatLng coordinates,
    required double headingDegrees,
    double speedMps = 8,
    double accuracyMeters = 12,
  }) {
    return DriverLocationUpdate(
      rideId: rideId,
      eventId: _uuid.v4(),
      coordinates: coordinates,
      headingDegrees: headingDegrees,
      speedMps: speedMps,
      accuracyMeters: accuracyMeters,
      timestamp: DateTime.now(),
      sequence: ++_sequence,
    );
  }

  RideRealtimeEvent buildEvent({
    required String name,
    required String rideId,
    Map<String, dynamic> payload = const {},
  }) {
    return RideRealtimeEvent(
      name: name,
      rideId: rideId,
      eventId: _uuid.v4(),
      timestamp: DateTime.now(),
      sequence: ++_sequence,
      payload: payload,
    );
  }

  Future<void> dispose() async {
    await _statusController.close();
    await _locationController.close();
    await _eventController.close();
  }
}
