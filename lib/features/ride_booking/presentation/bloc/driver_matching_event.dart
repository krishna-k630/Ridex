part of 'driver_matching_bloc.dart';

sealed class DriverMatchingEvent extends Equatable {
  const DriverMatchingEvent();

  @override
  List<Object?> get props => [];
}

class DriverMatchingStarted extends DriverMatchingEvent {
  const DriverMatchingStarted(this.ride);

  final ActiveRide ride;

  @override
  List<Object?> get props => [ride];
}

class DriverMatchingCancelled extends DriverMatchingEvent {
  const DriverMatchingCancelled();
}

class DriverMatchingRetried extends DriverMatchingEvent {
  const DriverMatchingRetried();
}
