import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../../../shared/models/lat_lng.dart';
import '../../domain/entities/route_info.dart';
import '../../domain/repositories/route_repository.dart';

part 'route_event.dart';
part 'route_state.dart';

/// Fetches driving routes via [RouteRepository].
/// Home trip orchestration still lives in [HomeBloc]; this bloc is available
/// for dedicated booking screens in later phases.
class RouteBloc extends Bloc<RouteEvent, RouteState> {
  RouteBloc(this._repository) : super(const RouteState()) {
    on<RouteRequested>(_onRequested);
    on<RouteCleared>(_onCleared);
  }

  final RouteRepository _repository;

  Future<void> _onRequested(
    RouteRequested event,
    Emitter<RouteState> emit,
  ) async {
    emit(state.copyWith(status: RouteStatus.loading, clearMessage: true));
    try {
      final RouteInfo route = await _repository.getDrivingRoute(
        origin: event.origin,
        destination: event.destination,
        waypoints: event.waypoints,
      );
      emit(state.copyWith(status: RouteStatus.ready, route: route));
    } on Failure catch (failure) {
      emit(
        state.copyWith(
          status: RouteStatus.failure,
          message: failure.message,
          clearRoute: true,
        ),
      );
    }
  }

  void _onCleared(RouteCleared event, Emitter<RouteState> emit) {
    emit(const RouteState());
  }
}
