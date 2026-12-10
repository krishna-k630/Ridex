part of 'driver_tracking_bloc.dart';

class DriverTrackingState extends Equatable {
  const DriverTrackingState({
    this.pose,
    this.trail = const [],
  });

  final DriverPose? pose;
  final List<LatLng> trail;

  DriverTrackingState copyWith({
    DriverPose? pose,
    List<LatLng>? trail,
  }) {
    return DriverTrackingState(
      pose: pose ?? this.pose,
      trail: trail ?? this.trail,
    );
  }

  @override
  List<Object?> get props => [pose, trail];
}
