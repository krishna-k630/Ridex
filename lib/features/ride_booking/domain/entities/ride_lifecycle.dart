/// Authoritative ride lifecycle for booking (Phase 3) and execution (Phase 4).
enum RideLifecycleStatus {
  idle,
  fareLoading,
  fareCalculated,
  vehicleSelected,
  bookingConfirmed,
  searchingDriver,
  driverAssigned,
  captainApproaching,
  captainArrived,
  awaitingOtp,
  otpVerified,
  rideStarted,
  rideInProgress,
  destinationApproaching,
  destinationReached,
  rideCompleted,
  requestTimedOut,
  noDriversAvailable,
  rideCancelled,
  connectionLost,
  reconnecting,
  error,
}

extension RideLifecycleStatusX on RideLifecycleStatus {
  bool get isActiveTracking => switch (this) {
        RideLifecycleStatus.driverAssigned ||
        RideLifecycleStatus.captainApproaching ||
        RideLifecycleStatus.captainArrived ||
        RideLifecycleStatus.awaitingOtp ||
        RideLifecycleStatus.otpVerified ||
        RideLifecycleStatus.rideStarted ||
        RideLifecycleStatus.rideInProgress ||
        RideLifecycleStatus.destinationApproaching =>
          true,
        _ => false,
      };

  bool get isTerminal => switch (this) {
        RideLifecycleStatus.rideCompleted ||
        RideLifecycleStatus.rideCancelled ||
        RideLifecycleStatus.error =>
          true,
        _ => false,
      };

  String get label => switch (this) {
        RideLifecycleStatus.driverAssigned => 'Captain assigned',
        RideLifecycleStatus.captainApproaching => 'Captain on the way',
        RideLifecycleStatus.captainArrived => 'Captain has arrived',
        RideLifecycleStatus.awaitingOtp => 'Share ride OTP',
        RideLifecycleStatus.otpVerified => 'OTP verified',
        RideLifecycleStatus.rideStarted => 'Ride started',
        RideLifecycleStatus.rideInProgress => 'Ride in progress',
        RideLifecycleStatus.destinationApproaching => 'Approaching destination',
        RideLifecycleStatus.destinationReached => 'Destination reached',
        RideLifecycleStatus.rideCompleted => 'Ride completed',
        RideLifecycleStatus.rideCancelled => 'Ride cancelled',
        RideLifecycleStatus.connectionLost => 'Connection lost',
        RideLifecycleStatus.reconnecting => 'Reconnecting…',
        _ => name,
      };
}
