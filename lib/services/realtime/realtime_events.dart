import '../../shared/map_motion/location_sample.dart';
import '../../shared/models/lat_lng.dart';

/// Shared event contracts aligned with RideX Captain.
abstract final class RealtimeEventNames {
  /// Customer brief live captain GPS event.
  static const String locationUpdate = 'location:update';

  /// Legacy / Phase-4 compatible captain GPS event.
  static const String driverLocationUpdate = 'driver:location:update';
  static const String rideAssigned = 'ride:assigned';
  static const String rideArriving = 'ride:arriving';
  static const String rideArrived = 'ride:arrived';
  static const String rideStarted = 'ride:started';
  static const String rideStatusUpdate = 'ride:status:update';
  static const String rideCompleted = 'ride:completed';
  static const String rideCancelled = 'ride:cancelled';
}

class DriverLocationUpdate {
  const DriverLocationUpdate({
    required this.rideId,
    required this.eventId,
    required this.coordinates,
    required this.headingDegrees,
    required this.speedMps,
    required this.accuracyMeters,
    required this.timestamp,
    required this.sequence,
    this.captainId,
    this.hasHeading = true,
    this.hasSpeed = true,
    this.receivedAt,
  });

  final String rideId;
  final String eventId;
  final LatLng coordinates;
  final double headingDegrees;
  final double speedMps;
  final double accuracyMeters;

  /// Captain device GPS time.
  final DateTime timestamp;

  /// Publisher sequence; 0 when the publisher sent none.
  final int sequence;
  final String? captainId;
  final bool hasHeading;
  final bool hasSpeed;

  /// This phone's clock when the event arrived.
  final DateTime? receivedAt;

  LocationSample toSample() => LocationSample(
    position: coordinates,
    timestamp: timestamp,
    receivedAt: receivedAt ?? DateTime.now(),
    rideId: rideId,
    captainId: captainId,
    headingDegrees: hasHeading ? headingDegrees : null,
    speedMps: hasSpeed ? speedMps : null,
    accuracyMeters: accuracyMeters,
    sequence: sequence > 0 ? sequence : null,
  );
}

class RideRealtimeEvent {
  const RideRealtimeEvent({
    required this.name,
    required this.rideId,
    required this.eventId,
    required this.timestamp,
    required this.sequence,
    this.payload = const {},
  });

  final String name;
  final String rideId;
  final String eventId;
  final DateTime timestamp;
  final int sequence;
  final Map<String, dynamic> payload;
}

enum RealtimeConnectionStatus {
  disconnected,
  connecting,
  connected,
  reconnecting,
  demoMode,
}
