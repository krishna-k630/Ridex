part of 'driver_matching_bloc.dart';

enum DriverMatchingStatus {
  idle,
  searching,
  assigned,
  timedOut,
  noDrivers,
  cancelled,
}

class DriverMatchingState extends Equatable {
  const DriverMatchingState({
    this.status = DriverMatchingStatus.idle,
    this.ride,
    this.driver,
    this.message,
  });

  final DriverMatchingStatus status;
  final ActiveRide? ride;
  final AssignedDriver? driver;
  final String? message;

  DriverMatchingState copyWith({
    DriverMatchingStatus? status,
    ActiveRide? ride,
    AssignedDriver? driver,
    String? message,
    bool clearDriver = false,
    bool clearMessage = false,
  }) {
    return DriverMatchingState(
      status: status ?? this.status,
      ride: ride ?? this.ride,
      driver: clearDriver ? null : (driver ?? this.driver),
      message: clearMessage ? null : (message ?? this.message),
    );
  }

  @override
  List<Object?> get props => [status, ride, driver, message];
}
