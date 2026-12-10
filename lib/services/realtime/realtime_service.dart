import 'realtime_events.dart';

/// Abstraction for Socket.IO-style realtime. Production uses [SocketRealtimeService].
abstract class RealtimeService {
  Stream<RealtimeConnectionStatus> get connectionStatus;

  Stream<DriverLocationUpdate> get driverLocations;

  Stream<RideRealtimeEvent> get rideEvents;

  Future<void> connect({required String authToken});

  Future<void> disconnect();

  Future<void> joinRideRoom(String rideId);

  Future<void> leaveRideRoom(String rideId);

  bool get isConnected;
}
