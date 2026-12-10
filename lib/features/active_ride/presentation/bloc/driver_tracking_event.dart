part of 'driver_tracking_bloc.dart';

sealed class DriverTrackingEvent extends Equatable {
  const DriverTrackingEvent();

  @override
  List<Object?> get props => const [];
}

class DriverPoseUpdated extends DriverTrackingEvent {
  const DriverPoseUpdated(this.pose);

  final DriverPose pose;

  @override
  List<Object?> get props => [pose];
}

class DriverTrackingCleared extends DriverTrackingEvent {
  const DriverTrackingCleared();
}
