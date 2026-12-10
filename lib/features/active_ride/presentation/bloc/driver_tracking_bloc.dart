import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/driver_pose.dart';
import '../../../../shared/models/lat_lng.dart';

part 'driver_tracking_event.dart';
part 'driver_tracking_state.dart';

/// Presentation helper for smooth captain marker pose (fed by [RideBloc]).
class DriverTrackingBloc
    extends Bloc<DriverTrackingEvent, DriverTrackingState> {
  DriverTrackingBloc() : super(const DriverTrackingState()) {
    on<DriverPoseUpdated>(_onPose);
    on<DriverTrackingCleared>((_, emit) => emit(const DriverTrackingState()));
  }

  void _onPose(DriverPoseUpdated event, Emitter<DriverTrackingState> emit) {
    final DriverPose next = event.pose;
    final DriverPose? prev = state.pose;
    // Ignore stale / out-of-order GPS when sequence regresses.
    if (prev != null && next.sequence < prev.sequence) return;
    emit(
      state.copyWith(
        pose: next,
        trail: [
          ...state.trail.take(40),
          next.coordinates,
        ],
      ),
    );
  }
}
