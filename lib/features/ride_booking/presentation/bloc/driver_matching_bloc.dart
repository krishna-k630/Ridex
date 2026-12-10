import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/active_ride.dart';
import '../../domain/entities/assigned_driver.dart';
import '../../domain/repositories/ride_repository.dart';
import '../../domain/services/ride_matching_service.dart';

part 'driver_matching_event.dart';
part 'driver_matching_state.dart';

class DriverMatchingBloc
    extends Bloc<DriverMatchingEvent, DriverMatchingState> {
  DriverMatchingBloc(this._rideRepository)
      : super(const DriverMatchingState()) {
    on<DriverMatchingStarted>(_onStarted);
    on<DriverMatchingCancelled>(_onCancelled);
    on<DriverMatchingRetried>(_onRetried);
  }

  final RideRepository _rideRepository;

  Future<void> _onStarted(
    DriverMatchingStarted event,
    Emitter<DriverMatchingState> emit,
  ) async {
    emit(
      state.copyWith(
        status: DriverMatchingStatus.searching,
        ride: event.ride,
        clearDriver: true,
        clearMessage: true,
      ),
    );

    final RideMatchResult result = await _rideRepository.searchDriver(event.ride);
    switch (result.outcome) {
      case RideMatchOutcome.assigned:
        emit(
          state.copyWith(
            status: DriverMatchingStatus.assigned,
            driver: result.driver,
          ),
        );
      case RideMatchOutcome.timedOut:
        emit(
          state.copyWith(
            status: DriverMatchingStatus.timedOut,
            message: result.message,
          ),
        );
      case RideMatchOutcome.noDrivers:
        emit(
          state.copyWith(
            status: DriverMatchingStatus.noDrivers,
            message: result.message,
          ),
        );
    }
  }

  Future<void> _onCancelled(
    DriverMatchingCancelled event,
    Emitter<DriverMatchingState> emit,
  ) async {
    await _rideRepository.cancelSearch();
    emit(
      state.copyWith(
        status: DriverMatchingStatus.cancelled,
        message: 'Search cancelled',
      ),
    );
  }

  Future<void> _onRetried(
    DriverMatchingRetried event,
    Emitter<DriverMatchingState> emit,
  ) async {
    final ActiveRide? ride = state.ride;
    if (ride == null) return;
    add(DriverMatchingStarted(ride));
  }
}
