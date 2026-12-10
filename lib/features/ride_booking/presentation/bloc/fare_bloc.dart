import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../domain/entities/fare_estimate.dart';
import '../../domain/repositories/fare_repository.dart';

part 'fare_event.dart';
part 'fare_state.dart';

class FareBloc extends Bloc<FareEvent, FareState> {
  FareBloc(this._repository) : super(const FareState()) {
    on<FareEstimatesRequested>(_onRequested);
    on<FareCouponApplied>(_onCoupon);
  }

  final FareRepository _repository;

  Future<void> _onRequested(
    FareEstimatesRequested event,
    Emitter<FareState> emit,
  ) async {
    emit(
      state.copyWith(
        status: FareStatus.loading,
        distanceMeters: event.distanceMeters,
        durationSeconds: event.durationSeconds,
        clearMessage: true,
      ),
    );
    try {
      final List<FareEstimate> estimates = await _repository.estimateFares(
        distanceMeters: event.distanceMeters,
        durationSeconds: event.durationSeconds,
        couponCode: event.couponCode ?? state.couponCode,
      );
      emit(
        state.copyWith(
          status: FareStatus.ready,
          estimates: estimates,
          couponCode: event.couponCode ?? state.couponCode,
          distanceMeters: event.distanceMeters,
          durationSeconds: event.durationSeconds,
        ),
      );
    } on Failure catch (failure) {
      emit(
        state.copyWith(
          status: FareStatus.failure,
          message: failure.message,
        ),
      );
    }
  }

  Future<void> _onCoupon(
    FareCouponApplied event,
    Emitter<FareState> emit,
  ) async {
    if (state.distanceMeters == null || state.durationSeconds == null) {
      emit(state.copyWith(couponCode: event.code));
      return;
    }
    add(
      FareEstimatesRequested(
        distanceMeters: state.distanceMeters!,
        durationSeconds: state.durationSeconds!,
        couponCode: event.code,
      ),
    );
  }
}
