part of 'ride_bloc.dart';

sealed class RideEvent extends Equatable {
  const RideEvent();

  @override
  List<Object?> get props => const [];
}

class RideSessionStarted extends RideEvent {
  const RideSessionStarted(this.ride);

  final ActiveRide ride;

  @override
  List<Object?> get props => [ride];
}

class RideRestoreRequested extends RideEvent {
  const RideRestoreRequested();
}

class RideLocationTick extends RideEvent {
  const RideLocationTick(this.update, this.sample);

  final DriverLocationUpdate update;

  /// The accepted sample (already through [LocationStreamManager]).
  final LocationSample sample;

  @override
  List<Object?> get props => [update.eventId, update.sequence];
}

class RideRealtimeStatus extends RideEvent {
  const RideRealtimeStatus(this.event);

  final RideRealtimeEvent event;

  @override
  List<Object?> get props => [event.eventId];
}

class RideConnectionChanged extends RideEvent {
  const RideConnectionChanged(this.status);

  final RealtimeConnectionStatus status;

  @override
  List<Object?> get props => [status];
}

class RideSimulateOtpVerified extends RideEvent {
  const RideSimulateOtpVerified();
}

class RideCancelRequested extends RideEvent {
  const RideCancelRequested(this.reason);

  final CancellationReason reason;

  @override
  List<Object?> get props => [reason];
}

class RideCameraMoved extends RideEvent {
  const RideCameraMoved(this.camera);

  final MapCamera camera;

  @override
  List<Object?> get props => [camera];
}

class RideFollowToggled extends RideEvent {
  const RideFollowToggled(this.follow);

  final bool follow;

  @override
  List<Object?> get props => [follow];
}

class RideRecenterRequested extends RideEvent {
  const RideRecenterRequested();
}

/// Connect (if needed) and join the backend order room to receive partner GPS.
class RideLocatePartnerRequested extends RideEvent {
  const RideLocatePartnerRequested();
}

class RideClearSession extends RideEvent {
  const RideClearSession();
}

/// The live map detected a real route deviation at [from].
class RideRerouteRequested extends RideEvent {
  const RideRerouteRequested(this.from, {this.force = false});

  final LatLng from;

  /// Skip the 20 s throttle: the route for this leg has not been fetched
  /// from the captain's position yet.
  final bool force;

  @override
  List<Object?> get props => [from, force];
}

/// Debug builds only: drive the bike along the current route with
/// synthetic fixes through the normal pipeline, to check motion indoors.
class RideDebugReplayToggled extends RideEvent {
  const RideDebugReplayToggled();
}
